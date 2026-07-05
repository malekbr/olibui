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

let inject effect =
  Ui_effect.Expert.eval ~on_exn:Exn.raise_without_backtrace effect ~f:(fun () -> ())
;;

module Widget = struct
  type 'a t =
    { control : 'a Ui.Control.t
    ; path : Bonsai.Path.t
    }

  let create control graph =
    let path = Bonsai.path graph in
    let control = Bonsai.scope_model (module Bonsai.Path) ~on:path ~for_:control graph in
    let%map path and control in
    { control; path }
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
end

module Window = struct
  let run
    ?(optimize = true)
    ?(start = Time_ns.now ())
    ?(tick_every = Time_ns.Span.of_ms 16.0)
    ~title
    ~width
    ~height
    ?(has_menubar = false)
    ?(margined = Bonsai.return false)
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
      Bonsai.Edge.on_change
        title
        ~equal:String.equal
        ~callback:
          (Bonsai.return (fun title ->
             Ui_effect.of_sync_fun
               (fun title -> Ui.Window.ui_window_set_title window title)
               title))
        graph;
      Bonsai.Edge.on_change
        margined
        ~equal:Bool.equal
        ~callback:
          (Bonsai.return (fun margined ->
             Ui_effect.of_sync_fun
               (fun margined -> Ui.Window.ui_window_set_margined window margined)
               margined))
        graph;
      Bonsai.Edge.on_change
        child
        ~equal:Widget.Packed.Equal_by_path.equal
        ~callback:
          (Bonsai.return (fun child ->
             Ui_effect.of_thunk (fun () ->
               let (Widget.Packed.T { control; _ }) = child in
               Ui.Window.ui_window_set_child window control)))
        graph;
      Bonsai.return ()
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
      ; render = (fun ~schedule:_ () -> ())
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

let replace_list before after ~remove ~add =
  List.iteri before ~f:(fun i _ -> remove (List.length before - i - 1));
  List.iter after ~f:add
;;

module Box = struct
  let create new_box ?(padded = Bonsai.return false) children (graph @ local) =
    let box =
      Widget.create (fun _graph -> new_box () |> Or_null.value_exn |> Bonsai.return) graph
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

  let vertical ?padded children (graph @ local) =
    create Ui.Box.ui_new_vertical_box ?padded children graph
  ;;

  let horizontal ?padded children (graph @ local) =
    create Ui.Box.ui_new_horizontal_box ?padded children graph
  ;;
end

module Label = struct
  let create ~text (graph @ local) =
    let label =
      Widget.create
        (fun _graph ->
          Ui.Label.ui_new_label ~text:"" |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      text
      ~equal:String.equal
      ~callback:
        (let%map label in
         fun text ->
           Ui_effect.of_sync_fun
             (fun text -> Ui.Label.ui_label_set_text label.control text)
             text)
      graph;
    label
  ;;
end

module Button = struct
  let create ~text ?(on_clicked = Bonsai.return Ui_effect.Ignore) (graph @ local) =
    let button =
      Widget.create
        (fun _graph ->
          Ui.Button.ui_new_button ~text:"" |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      text
      ~equal:String.equal
      ~callback:
        (let%map button in
         fun text ->
           Ui_effect.of_sync_fun
             (fun text -> Ui.Button.ui_button_set_text button.control text)
             text)
      graph;
    Bonsai.Edge.on_change
      on_clicked
      ~equal:phys_equal
      ~callback:
        (let%map button in
         fun on_clicked ->
           Ui_effect.of_sync_fun
             (fun on_clicked ->
               Ui.Button.ui_button_on_clicked button.control (fun () -> inject on_clicked))
             on_clicked)
      graph;
    button
  ;;
end

module Entry = struct
  let create_generic
    f
    ?(read_only = Bonsai.return false)
    ~text
    ?(on_changed = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let entry =
      Widget.create (fun _graph -> f () |> Or_null.value_exn |> Bonsai.return) graph
    in
    Bonsai.Edge.on_change
      read_only
      ~equal:Bool.equal
      ~callback:
        (let%map entry in
         fun read_only ->
           Ui_effect.of_sync_fun
             (fun read_only -> Ui.Entry.ui_entry_set_read_only entry.control read_only)
             read_only)
      graph;
    Bonsai.Edge.on_change
      text
      ~equal:String.equal
      ~callback:
        (let%map entry in
         fun text ->
           Ui_effect.of_sync_fun
             (fun text -> Ui.Entry.ui_entry_set_text entry.control text)
             text)
      graph;
    Bonsai.Edge.on_change
      on_changed
      ~equal:phys_equal
      ~callback:
        (let%map entry in
         fun on_changed ->
           Ui_effect.of_sync_fun
             (fun on_changed ->
               Ui.Entry.ui_entry_on_changed entry.control (fun () ->
                 inject (on_changed (Ui.Entry.ui_entry_text entry.control))))
             on_changed)
      graph;
    entry
  ;;

  let create ?read_only ~text ?on_changed (graph @ local) =
    create_generic Ui.Entry.ui_new_entry ?read_only ~text ?on_changed graph
  ;;

  let create_password ?read_only ~text ?on_changed (graph @ local) =
    create_generic Ui.Entry.ui_new_password_entry ?read_only ~text ?on_changed graph
  ;;
end

module Checkbox = struct
  let create
    ~text
    ~checked
    ?(on_toggled = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let checkbox =
      Widget.create
        (fun _graph ->
          Ui.Checkbox.ui_new_checkbox ~text:"" |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      text
      ~equal:String.equal
      ~callback:
        (let%map checkbox in
         fun text ->
           Ui_effect.of_sync_fun
             (fun text -> Ui.Checkbox.ui_checkbox_set_text checkbox.control text)
             text)
      graph;
    Bonsai.Edge.on_change
      checked
      ~equal:Bool.equal
      ~callback:
        (let%map checkbox in
         fun checked ->
           Ui_effect.of_sync_fun
             (fun checked -> Ui.Checkbox.ui_checkbox_set_checked checkbox.control checked)
             checked)
      graph;
    Bonsai.Edge.on_change
      on_toggled
      ~equal:phys_equal
      ~callback:
        (let%map checkbox in
         fun on_toggled ->
           Ui_effect.of_sync_fun
             (fun on_toggled ->
               Ui.Checkbox.ui_checkbox_on_toggled checkbox.control (fun () ->
                 inject (on_toggled (Ui.Checkbox.ui_checkbox_checked checkbox.control))))
             on_toggled)
      graph;
    checkbox
  ;;
end

module Slider = struct
  let create
    ~min
    ~max
    ~value
    ?(has_tool_tip = Bonsai.return true)
    ?(on_changed = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let slider =
      Widget.create
        (fun _graph ->
          Ui.Slider.ui_new_slider ~min:0 ~max:100 |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      (let%map min and max in
       min, max)
      ~equal:[%equal: int * int]
      ~callback:
        (let%map slider in
         fun (min, max) ->
           Ui_effect.of_sync_fun
             (fun (min, max) -> Ui.Slider.ui_slider_set_range slider.control ~min ~max)
             (min, max))
      graph;
    Bonsai.Edge.on_change
      value
      ~equal:Int.equal
      ~callback:
        (let%map slider in
         fun value ->
           Ui_effect.of_sync_fun
             (fun value -> Ui.Slider.ui_slider_set_value slider.control value)
             value)
      graph;
    Bonsai.Edge.on_change
      has_tool_tip
      ~equal:Bool.equal
      ~callback:
        (let%map slider in
         fun has_tool_tip ->
           Ui_effect.of_sync_fun
             (fun has_tool_tip ->
               Ui.Slider.ui_slider_set_has_tool_tip slider.control has_tool_tip)
             has_tool_tip)
      graph;
    Bonsai.Edge.on_change
      on_changed
      ~equal:phys_equal
      ~callback:
        (let%map slider in
         fun on_changed ->
           Ui_effect.of_sync_fun
             (fun on_changed ->
               Ui.Slider.ui_slider_on_changed slider.control (fun () ->
                 inject (on_changed (Ui.Slider.ui_slider_value slider.control))))
             on_changed)
      graph;
    slider
  ;;
end

module Spinbox = struct
  let create
    ~min
    ~max
    ~value
    ?(on_changed = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let spinbox =
      Widget.create
        (fun _graph ->
          Ui.Spinbox.ui_new_spinbox ~min:0 ~max:100 |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      (let%map min and max in
       min, max)
      ~equal:[%equal: int * int]
      ~callback:(Bonsai.return (fun _range -> Ui_effect.Ignore))
      graph;
    Bonsai.Edge.on_change
      value
      ~equal:Int.equal
      ~callback:
        (let%map spinbox in
         fun value ->
           Ui_effect.of_sync_fun
             (fun value -> Ui.Spinbox.ui_spinbox_set_value spinbox.control value)
             value)
      graph;
    Bonsai.Edge.on_change
      on_changed
      ~equal:phys_equal
      ~callback:
        (let%map spinbox in
         fun on_changed ->
           Ui_effect.of_sync_fun
             (fun on_changed ->
               Ui.Spinbox.ui_spinbox_on_changed spinbox.control (fun () ->
                 inject (on_changed (Ui.Spinbox.ui_spinbox_value spinbox.control))))
             on_changed)
      graph;
    spinbox
  ;;
end

module Progress_bar = struct
  let create ~value (graph @ local) =
    let progress_bar =
      Widget.create
        (fun _graph ->
          Ui.Progress_bar.ui_new_progress_bar () |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      value
      ~equal:Int.equal
      ~callback:
        (let%map progress_bar in
         fun value ->
           Ui_effect.of_sync_fun
             (fun value ->
               Ui.Progress_bar.ui_progress_bar_set_value progress_bar.control value)
             value)
      graph;
    progress_bar
  ;;
end

module Multiline_entry = struct
  let create
    ?(read_only = Bonsai.return false)
    ?(wrap = Bonsai.return true)
    ~text
    ?(on_changed = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let entry =
      Widget.create
        (fun _graph ->
          Ui.Multiline_entry.ui_new_multiline_entry ()
          |> Or_null.value_exn
          |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      wrap
      ~equal:Bool.equal
      ~callback:(Bonsai.return (fun _wrap -> Ui_effect.Ignore))
      graph;
    Bonsai.Edge.on_change
      read_only
      ~equal:Bool.equal
      ~callback:
        (let%map entry in
         fun read_only ->
           Ui_effect.of_sync_fun
             (fun read_only ->
               Ui.Multiline_entry.ui_multiline_entry_set_read_only entry.control read_only)
             read_only)
      graph;
    Bonsai.Edge.on_change
      text
      ~equal:String.equal
      ~callback:
        (let%map entry in
         fun text ->
           Ui_effect.of_sync_fun
             (fun text ->
               Ui.Multiline_entry.ui_multiline_entry_set_text entry.control text)
             text)
      graph;
    Bonsai.Edge.on_change
      on_changed
      ~equal:phys_equal
      ~callback:
        (let%map entry in
         fun on_changed ->
           Ui_effect.of_sync_fun
             (fun on_changed ->
               Ui.Multiline_entry.ui_multiline_entry_on_changed entry.control (fun () ->
                 inject
                   (on_changed (Ui.Multiline_entry.ui_multiline_entry_text entry.control))))
             on_changed)
      graph;
    entry
  ;;
end

module Combobox = struct
  let create
    ~items
    ~selected
    ?(on_selected = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let combobox =
      Widget.create
        (fun _graph ->
          Ui.Combobox.ui_new_combobox () |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      items
      ~equal:[%equal: string list]
      ~callback:
        (let%map combobox in
         fun items ->
           Ui_effect.of_sync_fun
             (fun items ->
               Ui.Combobox.ui_combobox_clear combobox.control;
               List.iter items ~f:(Ui.Combobox.ui_combobox_append combobox.control))
             items)
      graph;
    Bonsai.Edge.on_change
      selected
      ~equal:Int.equal
      ~callback:
        (let%map combobox in
         fun selected ->
           Ui_effect.of_sync_fun
             (fun selected ->
               Ui.Combobox.ui_combobox_set_selected combobox.control selected)
             selected)
      graph;
    Bonsai.Edge.on_change
      on_selected
      ~equal:phys_equal
      ~callback:
        (let%map combobox in
         fun on_selected ->
           Ui_effect.of_sync_fun
             (fun on_selected ->
               Ui.Combobox.ui_combobox_on_selected combobox.control (fun () ->
                 inject (on_selected (Ui.Combobox.ui_combobox_selected combobox.control))))
             on_selected)
      graph;
    combobox
  ;;
end

module Radio_buttons = struct
  let create
    ~items
    ~selected
    ?(on_selected = Bonsai.return (fun _ -> Ui_effect.Ignore))
    (graph @ local)
    =
    let radio_buttons =
      Widget.create
        (fun _graph ->
          let radio_buttons =
            Ui.Radio_buttons.ui_new_radio_buttons () |> Or_null.value_exn
          in
          Bonsai.return radio_buttons)
        graph
    in
    Bonsai.Edge.on_change'
      items
      ~equal:[%equal: string list]
      ~callback:
        (let%map radio_buttons in
         fun before after ->
           let before = Option.value before ~default:[] in
           Ui_effect.of_sync_fun
             (fun () ->
               change_append_only_list
                 before
                 after
                 ~equal:String.equal
                 ~remove:(fun _ _ -> ())
                 ~add:(Ui.Radio_buttons.ui_radio_buttons_append radio_buttons.control))
             ())
      graph;
    Bonsai.Edge.on_change
      selected
      ~equal:Int.equal
      ~callback:
        (let%map radio_buttons in
         fun selected ->
           Ui_effect.of_sync_fun
             (fun selected ->
               Ui.Radio_buttons.ui_radio_buttons_set_selected
                 radio_buttons.control
                 selected)
             selected)
      graph;
    Bonsai.Edge.on_change
      on_selected
      ~equal:phys_equal
      ~callback:
        (let%map radio_buttons in
         fun on_selected ->
           Ui_effect.of_sync_fun
             (fun on_selected ->
               Ui.Radio_buttons.ui_radio_buttons_on_selected
                 radio_buttons.control
                 (fun () ->
                    inject
                      (on_selected
                         (Ui.Radio_buttons.ui_radio_buttons_selected
                            radio_buttons.control))))
             on_selected)
      graph;
    radio_buttons
  ;;
end

module Group = struct
  let create ~title ?(margined = Bonsai.return false) child (graph @ local) =
    let group =
      Widget.create
        (fun _graph ->
          Ui.Group.ui_new_group ~title:"" |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change
      child
      ~equal:Widget.Packed.Equal_by_path.equal
      ~callback:
        (let%map group in
         fun child ->
           Ui_effect.of_thunk (fun () ->
             let (Widget.Packed.T { control; _ }) = child in
             Ui.Group.ui_group_set_child group.control control))
      graph;
    Bonsai.Edge.on_change
      title
      ~equal:String.equal
      ~callback:
        (let%map group in
         fun title ->
           Ui_effect.of_sync_fun
             (fun title -> Ui.Group.ui_group_set_title group.control title)
             title)
      graph;
    Bonsai.Edge.on_change
      margined
      ~equal:Bool.equal
      ~callback:
        (let%map group in
         fun margined ->
           Ui_effect.of_sync_fun
             (fun margined -> Ui.Group.ui_group_set_margined group.control margined)
             margined)
      graph;
    group
  ;;
end

module Form = struct
  let create ?(padded = Bonsai.return false) rows (graph @ local) =
    let form =
      Widget.create
        (fun _graph -> Ui.Form.ui_new_form () |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change'
      rows
      ~equal:[%equal: (string * stretchy:bool * Widget.Packed.Equal_by_path.t) list]
      ~callback:
        (let%map form in
         fun before after ->
           let before = Option.value before ~default:[] in
           Ui_effect.of_sync_fun
             (fun () ->
               replace_list
                 before
                 after
                 ~remove:(Ui.Form.ui_form_delete form.control)
                 ~add:(fun (label, ~stretchy, child) ->
                   let (Widget.Packed.T { control; _ }) = child in
                   Ui.Form.ui_form_append form.control label control stretchy))
             ())
      graph;
    Bonsai.Edge.on_change
      padded
      ~equal:Bool.equal
      ~callback:
        (let%map form in
         fun padded ->
           Ui_effect.of_sync_fun
             (fun padded -> Ui.Form.ui_form_set_padded form.control padded)
             padded)
      graph;
    form
  ;;
end

module Tab = struct
  let create
    ?(selected = Bonsai.return 0)
    ?(on_selected = Bonsai.return (fun _ -> Ui_effect.Ignore))
    pages
    (graph @ local)
    =
    let tab =
      Widget.create
        (fun _graph -> Ui.Tab.ui_new_tab () |> Or_null.value_exn |> Bonsai.return)
        graph
    in
    Bonsai.Edge.on_change'
      pages
      ~equal:[%equal: (string * Widget.Packed.Equal_by_path.t) list]
      ~callback:
        (let%map tab in
         fun before after ->
           let before = Option.value before ~default:[] in
           Ui_effect.of_sync_fun
             (fun () ->
               replace_list
                 before
                 after
                 ~remove:(Ui.Tab.ui_tab_delete tab.control)
                 ~add:(fun (label, child) ->
                   let (Widget.Packed.T { control; _ }) = child in
                   Ui.Tab.ui_tab_append tab.control label control))
             ())
      graph;
    Bonsai.Edge.on_change
      selected
      ~equal:Int.equal
      ~callback:
        (let%map tab in
         fun selected ->
           Ui_effect.of_sync_fun
             (fun selected -> Ui.Tab.ui_tab_set_selected tab.control selected)
             selected)
      graph;
    Bonsai.Edge.on_change
      on_selected
      ~equal:phys_equal
      ~callback:
        (let%map tab in
         fun on_selected ->
           Ui_effect.of_sync_fun
             (fun on_selected ->
               Ui.Tab.ui_tab_on_selected tab.control (fun () ->
                 inject (on_selected (Ui.Tab.ui_tab_selected tab.control))))
             on_selected)
      graph;
    tab
  ;;
end
