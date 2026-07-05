open! Core
open! Bonsai.Let_syntax
module B = Libui_ng_bonsai

let app (local_ graph) =
  let title, set_title =
    Bonsai.state ~here:[%here] ~equal:String.equal "libui_ng bonsai smoke test" graph
  in
  let name, set_name =
    Bonsai.state ~here:[%here] ~equal:String.equal "Ada Lovelace" graph
  in
  let password, set_password =
    Bonsai.state ~here:[%here] ~equal:String.equal "not-secret" graph
  in
  let search, set_search =
    Bonsai.state ~here:[%here] ~equal:String.equal "bindings" graph
  in
  let notes, set_notes =
    Bonsai.state
      ~here:[%here]
      ~equal:String.equal
      "Edit fields, flip toggles, move sliders."
      graph
  in
  let enabled, set_enabled = Bonsai.state ~here:[%here] ~equal:Bool.equal true graph in
  let amount, set_amount = Bonsai.state ~here:[%here] ~equal:Int.equal 30 graph in
  let combo_selected, set_combo_selected =
    Bonsai.state ~here:[%here] ~equal:Int.equal 1 graph
  in
  let radio_selected, set_radio_selected =
    Bonsai.state ~here:[%here] ~equal:Int.equal 1 graph
  in
  let tab_selected, set_tab_selected =
    Bonsai.state ~here:[%here] ~equal:Int.equal 0 graph
  in
  let append_note =
    let%map notes and set_notes in
    fun line -> set_notes (notes ^ line)
  in
  let read_only = Bonsai.map enabled ~f:not in
  let title_label = B.Label.create ~text:title graph in
  let name_entry =
    B.Entry.create
      ~read_only
      ~text:name
      ~on_changed:
        (let%map set_name and set_title in
         fun text -> Ui_effect.Many [ set_name text; set_title text ])
      graph
  in
  let password_entry =
    B.Entry.create_password ~read_only ~text:password ~on_changed:set_password graph
  in
  let search_entry =
    B.Entry.create ~read_only ~text:search ~on_changed:set_search graph
  in
  let notes_entry = B.Multiline_entry.create ~text:notes ~on_changed:set_notes graph in
  let readonly_notes =
    B.Multiline_entry.create
      ~read_only:(Bonsai.return true)
      ~wrap:(Bonsai.return false)
      ~text:(Bonsai.return "Readonly non-wrapping text")
      graph
  in
  let form =
    B.Form.create
      ~padded:(Bonsai.return true)
      (let%map name_entry
       and password_entry
       and search_entry
       and notes_entry
       and readonly_notes in
       [ "Name", ~stretchy:false, B.Widget.pack name_entry
       ; "Password", ~stretchy:false, B.Widget.pack password_entry
       ; "Search", ~stretchy:false, B.Widget.pack search_entry
       ; "Notes", ~stretchy:true, B.Widget.pack notes_entry
       ; "Readonly", ~stretchy:true, B.Widget.pack readonly_notes
       ])
      graph
  in
  let form_page =
    B.Box.vertical
      ~padded:(Bonsai.return true)
      (let%map form in
       [ B.Widget.pack form, ~stretchy:true ])
      graph
  in
  let checkbox =
    B.Checkbox.create
      ~text:(Bonsai.return "Enable inputs")
      ~checked:enabled
      ~on_toggled:set_enabled
      graph
  in
  let spinbox =
    B.Spinbox.create
      ~min:(Bonsai.return 0)
      ~max:(Bonsai.return 100)
      ~value:amount
      ~on_changed:set_amount
      graph
  in
  let slider =
    B.Slider.create
      ~min:(Bonsai.return 0)
      ~max:(Bonsai.return 100)
      ~value:amount
      ~has_tool_tip:(Bonsai.return true)
      ~on_changed:set_amount
      graph
  in
  let progress = B.Progress_bar.create ~value:amount graph in
  let action =
    B.Button.create
      ~text:(Bonsai.return "Apply title")
      ~on_clicked:
        (let%map name and set_title in
         set_title name)
      graph
  in
  let controls_box =
    B.Box.vertical
      ~padded:(Bonsai.return true)
      (let%map checkbox and spinbox and slider and progress and action in
       [ B.Widget.pack checkbox, ~stretchy:false
       ; B.Widget.pack spinbox, ~stretchy:false
       ; B.Widget.pack slider, ~stretchy:false
       ; B.Widget.pack progress, ~stretchy:false
       ; B.Widget.pack action, ~stretchy:false
       ])
      graph
  in
  let controls_group =
    B.Group.create
      ~title:(Bonsai.return "Controls")
      ~margined:(Bonsai.return true)
      (let%map controls_box in
       B.Widget.pack controls_box)
      graph
  in
  let controls_page =
    B.Box.vertical
      ~padded:(Bonsai.return true)
      (let%map controls_group in
       [ B.Widget.pack controls_group, ~stretchy:true ])
      graph
  in
  let combo =
    B.Combobox.create
      ~items:(Bonsai.return [ "One"; "Two"; "Three" ])
      ~selected:combo_selected
      ~on_selected:
        (let%map set_combo_selected and append_note in
         fun selected ->
           Ui_effect.Many
             [ set_combo_selected selected
             ; append_note [%string "\nCombo selected: %{selected#Int}"]
             ])
      graph
  in
  let radios =
    B.Radio_buttons.create
      ~items:(Bonsai.return [ "Left"; "Center"; "Right" ])
      ~selected:radio_selected
      ~on_selected:
        (let%map set_radio_selected and set_title in
         fun selected ->
           Ui_effect.Many
             [ set_radio_selected selected
             ; set_title [%string "Radio selection %{selected#Int}"]
             ])
      graph
  in
  let choices_page =
    B.Box.vertical
      ~padded:(Bonsai.return true)
      (let%map combo and radios in
       [ B.Widget.pack combo, ~stretchy:false; B.Widget.pack radios, ~stretchy:false ])
      graph
  in
  let tabs =
    B.Tab.create
      ~selected:tab_selected
      ~on_selected:
        (let%map set_tab_selected and set_title in
         fun selected ->
           Ui_effect.Many
             [ set_tab_selected selected; set_title [%string "Tab %{selected#Int}"] ])
      (let%map form_page and controls_page and choices_page in
       [ "Form", B.Widget.pack form_page
       ; "Controls", B.Widget.pack controls_page
       ; "Choices", B.Widget.pack choices_page
       ])
      graph
  in
  Bonsai.Edge.lifecycle
    ~on_activate:
      (let%map append_note and set_amount in
       Ui_effect.Many [ append_note "\nBonsai lifecycle callback ran."; set_amount 60 ])
    graph;
  let root =
    B.Box.vertical
      ~padded:(Bonsai.return true)
      (let%map title_label and tabs in
       [ B.Widget.pack title_label, ~stretchy:false; B.Widget.pack tabs, ~stretchy:true ])
      graph
  in
  Bonsai.map root ~f:B.Widget.pack
;;

let () =
  B.Window.run
    ~title:(Bonsai.return "libui_ng bonsai smoke test")
    ~width:760
    ~height:560
    ~has_menubar:false
    ~margined:(Bonsai.return true)
    app
;;
