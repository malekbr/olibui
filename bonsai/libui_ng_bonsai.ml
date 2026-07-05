open! Core
open! Bonsai.Let_syntax
module Ui = Libui_ng.Bindings

type 'result t =
  { driver : 'result Bonsai_driver.t
  ; time_source : Bonsai.Time_source.t
  ; tick_every : Time_ns.Span.t
  ; render : schedule:(unit Ui_effect.t -> unit) -> 'result -> unit
  ; mutable stopped : bool
  }

let rec flush t =
  Bonsai_driver.flush t.driver;
  t.driver |> Bonsai_driver.result |> t.render ~schedule:(schedule_event t);
  Bonsai_driver.trigger_lifecycles t.driver

and schedule_event t event =
  Bonsai_driver.schedule_event t.driver event;
  Ui.ui_queue_main (fun () -> flush t)
;;

let result t = Bonsai_driver.result t.driver

let install_timer t =
  Ui.ui_timer ~milliseconds:(Time_ns.Span.to_int_ms t.tick_every) (fun () ->
    if t.stopped
    then false
    else (
      Bonsai.Time_source.advance_clock t.time_source ~to_:(Time_ns.now ());
      flush t;
      true))
;;

let create
  ?(optimize = true)
  ?(start = Time_ns.now ())
  ?(tick_every = Time_ns.Span.of_ms 16.0)
  ~render
  computation
  =
  let time_source = Bonsai.Time_source.create ~start in
  let driver =
    Bonsai_driver.create
      ~optimize
      ~instrumentation:(Bonsai_driver.Instrumentation.default_for_test_handles ())
      ~time_source
      computation
  in
  { driver
  ; time_source
  ; tick_every
  ; render = (fun ~schedule:_ -> render)
  ; stopped = false
  }
;;

let run t =
  t.stopped <- false;
  flush t;
  install_timer t;
  Ui.ui_main ()
;;

let stop t =
  t.stopped <- true;
  Ui.ui_quit ()
;;

let invalidate_observers t = Bonsai_driver.Expert.invalidate_observers t.driver

module Widget = struct
  type 'a t =
    { control : 'a Ui.Control.t
    ; render : schedule:(unit Ui_effect.t -> unit) -> unit
    ; path : Bonsai.Path.t
    }

  let render t ~schedule = t.render ~schedule

  let create control ~render graph =
    let path = Bonsai.path graph in
    let control = Bonsai.scope_model (module Bonsai.Path) ~on:path ~for_:control graph in
    (* TODO remove render once all callsites are updated *)
    let render ~schedule:_ =
      let schedule effect =
        Ui_effect.Expert.eval ~on_exn:Exn.raise_without_backtrace effect ~f:(fun () -> ())
      in
      render ~schedule
    in
    let%map path and control in
    { control; render; path }
  ;;

  module Packed = struct
    type 'a unpacked = 'a t
    type t = T : _ unpacked -> t [@@unboxed]

    module Equal_by_path = struct
      type nonrec t = t

      let equal (T a) (T b) = Bonsai.Path.equal a.path b.path
    end
  end

  let pack t = Packed.T t
  let render_packed (Packed.T t) ~schedule = render t ~schedule
end

module Window = struct
  type render_state =
    { title : string
    ; margined : bool
    ; child : Widget.Packed.t
    }

  let run
    ?(optimize = true)
    ?(start = Time_ns.now ())
    ?(tick_every = Time_ns.Span.of_ms 16.0)
    ~title
    ~width
    ~height
    ?(has_menubar = false)
    ?margined
    child
    =
    Ui.ui_init ~size:0n |> Or_null.iter ~f:failwith;
    let window =
      Ui.Window.ui_new_window ~title:"" ~width ~height ~has_menubar |> Or_null.value_exn
    in
    Ui.Window.ui_window_on_closing window (fun () ->
      Ui.ui_quit ();
      true);
    let computation graph =
      let child = child graph in
      Bonsai.Edge.lifecycle
        ~on_activate:
          (Bonsai.map child ~f:(fun child ->
             Ui_effect.of_thunk (fun () ->
               let (Widget.Packed.T { control; _ }) = child in
               Ui.Window.ui_window_set_child window control)))
        graph;
      Bonsai.map2
        (Bonsai.map2
           title
           (Bonsai.return (Option.value ~default:false margined))
           ~f:(fun title margined -> title, margined))
        child
        ~f:(fun (title, margined) child -> { title; margined; child })
    in
    let driver =
      let time_source = Bonsai.Time_source.create ~start in
      let driver =
        Bonsai_driver.create
          ~optimize
          ~instrumentation:(Bonsai_driver.Instrumentation.default_for_test_handles ())
          ~time_source
          computation
      in
      { driver
      ; time_source
      ; tick_every
      ; stopped = false
      ; render =
          (fun ~schedule { title; margined; child } ->
            Ui.Window.ui_window_set_title window title;
            Ui.Window.ui_window_set_margined window margined;
            Widget.render_packed child ~schedule)
      }
    in
    Ui.Control.ui_control_show window;
    run driver
  ;;
end

let change_append_only_list before after ~equal ~remove ~add =
  let rec loop before after i =
    match before, after with
    | a :: a_rest, b :: b_rest when equal a b -> loop a_rest b_rest (i + 1)
    | _ ->
      List.iteri before ~f:(fun excess value -> remove (excess + i) value);
      List.iter after ~f:(fun value -> add value)
  in
  loop before after 0
;;

module Box = struct
  let create new_box ?(padded = Bonsai.return false) children graph =
    let box =
      Widget.create
        (fun _graph -> new_box () |> Or_null.value_exn |> Bonsai.return)
        ~render:(fun ~schedule:_ -> ())
        graph
    in
    Bonsai.Edge.on_change
      padded
      ~equal:[%equal: bool]
      ~callback:
        (let%map box in
         fun padded ->
           Ui_effect.of_sync_fun
             (fun padded -> Ui.Box.ui_box_set_padded box.control padded)
             padded)
      graph;
    Bonsai.Edge.on_change'
      children
      ~equal:[%equal: (Widget.Packed.Equal_by_path.t * stretchy:bool) list]
      ~callback:
        (let%map box in
         fun before after ->
           let before = Option.value before ~default:[] in
           Ui_effect.of_sync_fun
             (fun () ->
               change_append_only_list
                 before
                 after
                 ~equal:[%equal: Widget.Packed.Equal_by_path.t * stretchy:bool]
                 ~remove:(fun i _value -> Ui.Box.ui_box_delete box.control i)
                 ~add:(fun (child, ~stretchy) ->
                   let (Widget.Packed.T { control; _ }) = child in
                   Ui.Box.ui_box_append box.control control stretchy))
             ())
      graph;
    box
  ;;

  let vertical ?padded children graph =
    create Ui.Box.ui_new_vertical_box ?padded children graph
  ;;

  let horizontal ?padded children graph =
    create Ui.Box.ui_new_horizontal_box ?padded children graph
  ;;
end

module Label = struct
  let create ~text _graph =
    let label = Ui.Label.ui_new_label ~text:"" |> Or_null.value_exn in
    Bonsai.map text ~f:(fun text ->
      Widget.create
        (fun _graph -> Bonsai.return label)
        ~render:(fun ~schedule:_ -> Ui.Label.ui_label_set_text label text))
  ;;
end

module Button = struct
  let create ~text ?on_clicked _graph =
    let button = Ui.Button.ui_new_button ~text:"" |> Or_null.value_exn in
    Bonsai.map2 text (Bonsai.return on_clicked) ~f:(fun text on_clicked ->
      Widget.create
        (fun _graph -> Bonsai.return button)
        ~render:(fun ~schedule ->
          Ui.Button.ui_button_set_text button text;
          Option.iter on_clicked ~f:(fun effect ->
            Ui.Button.ui_button_on_clicked button (fun () -> schedule effect))))
  ;;
end

module Entry = struct
  let create ?read_only ~text ?on_changed _graph =
    let entry = Ui.Entry.ui_new_entry () |> Or_null.value_exn in
    Bonsai.map2
      (Bonsai.map2
         (Bonsai.return (Option.value ~default:false read_only))
         text
         ~f:(fun read_only text -> read_only, text))
      (Bonsai.return on_changed)
      ~f:(fun (read_only, text) on_changed ->
        Widget.create
          (fun _graph -> Bonsai.return entry)
          ~render:(fun ~schedule ->
            Ui.Entry.ui_entry_set_read_only entry read_only;
            Ui.Entry.ui_entry_set_text entry text;
            Option.iter on_changed ~f:(fun on_changed ->
              Ui.Entry.ui_entry_on_changed entry (fun () ->
                schedule (on_changed (Ui.Entry.ui_entry_text entry))))))
  ;;
end

module Checkbox = struct
  let create ~text ~checked ?on_toggled _graph =
    let checkbox = Ui.Checkbox.ui_new_checkbox ~text:"" |> Or_null.value_exn in
    Bonsai.map2
      (Bonsai.map2 text checked ~f:(fun text checked -> text, checked))
      (Bonsai.return on_toggled)
      ~f:(fun (text, checked) on_toggled ->
        Widget.create
          (fun _graph -> Bonsai.return checkbox)
          ~render:(fun ~schedule ->
            Ui.Checkbox.ui_checkbox_set_text checkbox text;
            Ui.Checkbox.ui_checkbox_set_checked checkbox checked;
            Option.iter on_toggled ~f:(fun on_toggled ->
              Ui.Checkbox.ui_checkbox_on_toggled checkbox (fun () ->
                schedule (on_toggled (Ui.Checkbox.ui_checkbox_checked checkbox))))))
  ;;
end

module Slider = struct
  let create ~min ~max ~value ?has_tool_tip ?on_changed _graph =
    let slider = Ui.Slider.ui_new_slider ~min ~max |> Or_null.value_exn in
    Bonsai.map2
      (Bonsai.map2
         value
         (Bonsai.return (Option.value ~default:true has_tool_tip))
         ~f:(fun value has_tool_tip -> value, has_tool_tip))
      (Bonsai.return on_changed)
      ~f:(fun (value, has_tool_tip) on_changed ->
        Widget.create
          (fun _graph -> Bonsai.return slider)
          ~render:(fun ~schedule ->
            Ui.Slider.ui_slider_set_value slider value;
            Ui.Slider.ui_slider_set_has_tool_tip slider has_tool_tip;
            Option.iter on_changed ~f:(fun on_changed ->
              Ui.Slider.ui_slider_on_changed slider (fun () ->
                schedule (on_changed (Ui.Slider.ui_slider_value slider))))))
  ;;
end

module Spinbox = struct
  let create ~min ~max ~value ?on_changed _graph =
    let spinbox = Ui.Spinbox.ui_new_spinbox ~min ~max |> Or_null.value_exn in
    Bonsai.map2 value (Bonsai.return on_changed) ~f:(fun value on_changed ->
      Widget.create
        (fun _graph -> Bonsai.return spinbox)
        ~render:(fun ~schedule ->
          Ui.Spinbox.ui_spinbox_set_value spinbox value;
          Option.iter on_changed ~f:(fun on_changed ->
            Ui.Spinbox.ui_spinbox_on_changed spinbox (fun () ->
              schedule (on_changed (Ui.Spinbox.ui_spinbox_value spinbox))))))
  ;;
end

module Progress_bar = struct
  let create ~value _graph =
    let progress_bar = Ui.Progress_bar.ui_new_progress_bar () |> Or_null.value_exn in
    Bonsai.map value ~f:(fun value ->
      Widget.create
        (fun _graph -> Bonsai.return progress_bar)
        ~render:(fun ~schedule:_ ->
          Ui.Progress_bar.ui_progress_bar_set_value progress_bar value))
  ;;
end

module Multiline_entry = struct
  let create ?read_only ?(wrap = true) ~text ?on_changed _graph =
    let entry =
      (if wrap
       then Ui.Multiline_entry.ui_new_multiline_entry ()
       else Ui.Multiline_entry.ui_new_non_wrapping_multiline_entry ())
      |> Or_null.value_exn
    in
    Bonsai.map2
      (Bonsai.map2
         (Bonsai.return (Option.value ~default:false read_only))
         text
         ~f:(fun read_only text -> read_only, text))
      (Bonsai.return on_changed)
      ~f:(fun (read_only, text) on_changed ->
        Widget.create
          (fun _graph -> Bonsai.return entry)
          ~render:(fun ~schedule ->
            Ui.Multiline_entry.ui_multiline_entry_set_read_only entry read_only;
            Ui.Multiline_entry.ui_multiline_entry_set_text entry text;
            Option.iter on_changed ~f:(fun on_changed ->
              Ui.Multiline_entry.ui_multiline_entry_on_changed entry (fun () ->
                schedule (on_changed (Ui.Multiline_entry.ui_multiline_entry_text entry))))))
  ;;
end

module Combobox = struct
  let create ~items ~selected ?on_selected _graph =
    let combobox = Ui.Combobox.ui_new_combobox () |> Or_null.value_exn in
    Bonsai.map2
      (Bonsai.map2 items selected ~f:(fun items selected -> items, selected))
      (Bonsai.return on_selected)
      ~f:(fun (items, selected) on_selected ->
        Widget.create
          (fun _graph -> Bonsai.return combobox)
          ~render:(fun ~schedule ->
            Ui.Combobox.ui_combobox_clear combobox;
            List.iter items ~f:(Ui.Combobox.ui_combobox_append combobox);
            Ui.Combobox.ui_combobox_set_selected combobox selected;
            Option.iter on_selected ~f:(fun on_selected ->
              Ui.Combobox.ui_combobox_on_selected combobox (fun () ->
                schedule (on_selected (Ui.Combobox.ui_combobox_selected combobox))))))
  ;;
end

module Radio_buttons = struct
  let create ~items ~selected ?on_selected _graph =
    let radio_buttons = Ui.Radio_buttons.ui_new_radio_buttons () |> Or_null.value_exn in
    List.iter items ~f:(Ui.Radio_buttons.ui_radio_buttons_append radio_buttons);
    Bonsai.map2 selected (Bonsai.return on_selected) ~f:(fun selected on_selected ->
      Widget.create
        (fun _graph -> Bonsai.return radio_buttons)
        ~render:(fun ~schedule ->
          Ui.Radio_buttons.ui_radio_buttons_set_selected radio_buttons selected;
          Option.iter on_selected ~f:(fun on_selected ->
            Ui.Radio_buttons.ui_radio_buttons_on_selected radio_buttons (fun () ->
              schedule
                (on_selected (Ui.Radio_buttons.ui_radio_buttons_selected radio_buttons))))))
  ;;
end

module Group = struct
  let create ~title ?margined child graph =
    let group = Ui.Group.ui_new_group ~title:"" |> Or_null.value_exn in
    let child = child graph in
    Bonsai.Edge.lifecycle
      ~on_activate:
        (Bonsai.map child ~f:(fun child ->
           Ui_effect.of_thunk (fun () ->
             let (Widget.Packed.T { control; _ }) = child in
             Ui.Group.ui_group_set_child group control)))
      graph;
    Bonsai.map2
      (Bonsai.map2
         title
         (Bonsai.return (Option.value ~default:false margined))
         ~f:(fun title margined -> title, margined))
      child
      ~f:(fun (title, margined) child ->
        Widget.create
          (fun _graph -> Bonsai.return group)
          ~render:(fun ~schedule ->
            Ui.Group.ui_group_set_title group title;
            Ui.Group.ui_group_set_margined group margined;
            Widget.render_packed child ~schedule))
  ;;
end

module Form = struct
  let create ?padded rows graph =
    let form = Ui.Form.ui_new_form () |> Or_null.value_exn in
    let children = rows |> List.map ~f:(fun (_, _, child) -> child) |> Bonsai.all in
    Bonsai.Edge.lifecycle
      ~on_activate:
        (Bonsai.map children ~f:(fun children ->
           Ui_effect.of_thunk (fun () ->
             List.iter2_exn rows children ~f:(fun (label, stretchy, _) child ->
               let (Widget.Packed.T { control; _ }) = child in
               Ui.Form.ui_form_append form label control stretchy))))
      graph;
    Bonsai.map2
      (Bonsai.return (Option.value ~default:false padded))
      children
      ~f:(fun padded children ->
        Widget.create
          (fun _graph -> Bonsai.return form)
          ~render:(fun ~schedule ->
            Ui.Form.ui_form_set_padded form padded;
            List.iter children ~f:(Widget.render_packed ~schedule)))
  ;;
end

module Tab = struct
  let create ?selected ?on_selected pages graph =
    let tab = Ui.Tab.ui_new_tab () |> Or_null.value_exn in
    let children = pages |> List.map ~f:snd |> Bonsai.all in
    Bonsai.Edge.lifecycle
      ~on_activate:
        (Bonsai.map children ~f:(fun children ->
           Ui_effect.of_thunk (fun () ->
             List.iter2_exn pages children ~f:(fun (label, _) child ->
               let (Widget.Packed.T { control; _ }) = child in
               Ui.Tab.ui_tab_append tab label control))))
      graph;
    Bonsai.map2
      (Bonsai.map2
         (Bonsai.return (Option.value ~default:0 selected))
         (Bonsai.return on_selected)
         ~f:(fun selected on_selected -> selected, on_selected))
      children
      ~f:(fun (selected, on_selected) children ->
        Widget.create
          (fun _graph -> Bonsai.return tab)
          ~render:(fun ~schedule ->
            Ui.Tab.ui_tab_set_selected tab selected;
            Option.iter on_selected ~f:(fun on_selected ->
              Ui.Tab.ui_tab_on_selected tab (fun () ->
                schedule (on_selected (Ui.Tab.ui_tab_selected tab))));
            List.iter children ~f:(Widget.render_packed ~schedule)))
  ;;
end
