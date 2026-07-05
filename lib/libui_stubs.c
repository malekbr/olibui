#include "ui.h"
#include <caml/alloc.h>
#include <caml/callback.h>
#include <caml/custom.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <time.h>

#define Register_callback(ref)                                                 \
  do {                                                                         \
    ref = Val_null;                                                            \
    caml_register_generational_global_root(&ref);                              \
  } while (0);

// Types

#define Ui_control_val(v) uiControl(**((void ***)Data_custom_val(v)))

struct custom_operations caml_ui_window_operations = {
    "uiWindow",

    custom_finalize_default,
    custom_compare_default,
    custom_hash_default,
    custom_serialize_default,
    custom_deserialize_default,
    custom_compare_ext_default,
    custom_fixed_length_default};

typedef struct {
  uiWindow *window;
  value on_closing;
} uiWindowWithCallbacks;

#define Ui_window_val(v) (*((uiWindowWithCallbacks **)Data_custom_val(v)))

typedef struct {
  uiButton *button;
  value on_clicked;
} uiButtonWithCallbacks;

struct custom_operations caml_ui_button_operations = {
    "uiButton",

    custom_finalize_default,
    custom_compare_default,
    custom_hash_default,
    custom_serialize_default,
    custom_deserialize_default,
    custom_compare_ext_default,
    custom_fixed_length_default};

#define Ui_button_val(v) (*((uiButtonWithCallbacks **)Data_custom_val(v)))

#define Control_wrapper(name, c_type, type_name, callbacks)                    \
  typedef struct {                                                             \
    c_type *control;                                                           \
    callbacks                                                                  \
  } type_name;                                                                 \
                                                                               \
  struct custom_operations caml_ui_##name##_operations = {                     \
      "ui" #name,                                                              \
                                                                               \
      custom_finalize_default,                                                 \
      custom_compare_default,                                                  \
      custom_hash_default,                                                     \
      custom_serialize_default,                                                \
      custom_deserialize_default,                                              \
      custom_compare_ext_default,                                              \
      custom_fixed_length_default};                                            \
                                                                               \
  static value caml_ui_alloc_##name(c_type *control) {                         \
    if (control == NULL)                                                       \
      return Val_null;                                                         \
    type_name *wrapped = malloc(sizeof(type_name));                            \
    wrapped->control = control;                                                \
    value v = caml_alloc_custom(&caml_ui_##name##_operations,                  \
                                sizeof(type_name *), 0, 1);                   \
    *((type_name **)Data_custom_val(v)) = wrapped;                             \
    return v;                                                                  \
  }

Control_wrapper(box, uiBox, uiBoxWithCallbacks, )
Control_wrapper(checkbox, uiCheckbox, uiCheckboxWithCallbacks, value on_toggled;)
Control_wrapper(entry, uiEntry, uiEntryWithCallbacks, value on_changed;)
Control_wrapper(label, uiLabel, uiLabelWithCallbacks, )
Control_wrapper(tab, uiTab, uiTabWithCallbacks, value on_selected;)
Control_wrapper(group, uiGroup, uiGroupWithCallbacks, )
Control_wrapper(spinbox, uiSpinbox, uiSpinboxWithCallbacks, value on_changed;)
Control_wrapper(slider, uiSlider, uiSliderWithCallbacks,
                value on_changed; value on_released;)
Control_wrapper(progress_bar, uiProgressBar, uiProgressBarWithCallbacks, )
Control_wrapper(separator, uiSeparator, uiSeparatorWithCallbacks, )
Control_wrapper(combobox, uiCombobox, uiComboboxWithCallbacks, value on_selected;)
Control_wrapper(editable_combobox, uiEditableCombobox,
                uiEditableComboboxWithCallbacks, value on_changed;)
Control_wrapper(radio_buttons, uiRadioButtons, uiRadioButtonsWithCallbacks,
                value on_selected;)
Control_wrapper(date_time_picker, uiDateTimePicker,
                uiDateTimePickerWithCallbacks, value on_changed;)
Control_wrapper(multiline_entry, uiMultilineEntry,
                uiMultilineEntryWithCallbacks, value on_changed;)
Control_wrapper(font_button, uiFontButton, uiFontButtonWithCallbacks,
                value on_changed;)
Control_wrapper(color_button, uiColorButton, uiColorButtonWithCallbacks,
                value on_changed;)
Control_wrapper(form, uiForm, uiFormWithCallbacks, )
Control_wrapper(grid, uiGrid, uiGridWithCallbacks, )

#define Ui_box_val(v) (*((uiBoxWithCallbacks **)Data_custom_val(v)))
#define Ui_checkbox_val(v) (*((uiCheckboxWithCallbacks **)Data_custom_val(v)))
#define Ui_entry_val(v) (*((uiEntryWithCallbacks **)Data_custom_val(v)))
#define Ui_label_val(v) (*((uiLabelWithCallbacks **)Data_custom_val(v)))
#define Ui_tab_val(v) (*((uiTabWithCallbacks **)Data_custom_val(v)))
#define Ui_group_val(v) (*((uiGroupWithCallbacks **)Data_custom_val(v)))
#define Ui_spinbox_val(v) (*((uiSpinboxWithCallbacks **)Data_custom_val(v)))
#define Ui_slider_val(v) (*((uiSliderWithCallbacks **)Data_custom_val(v)))
#define Ui_progress_bar_val(v)                                                \
  (*((uiProgressBarWithCallbacks **)Data_custom_val(v)))
#define Ui_combobox_val(v) (*((uiComboboxWithCallbacks **)Data_custom_val(v)))
#define Ui_editable_combobox_val(v)                                           \
  (*((uiEditableComboboxWithCallbacks **)Data_custom_val(v)))
#define Ui_radio_buttons_val(v)                                               \
  (*((uiRadioButtonsWithCallbacks **)Data_custom_val(v)))
#define Ui_date_time_picker_val(v)                                            \
  (*((uiDateTimePickerWithCallbacks **)Data_custom_val(v)))
#define Ui_multiline_entry_val(v)                                             \
  (*((uiMultilineEntryWithCallbacks **)Data_custom_val(v)))
#define Ui_font_button_val(v)                                                 \
  (*((uiFontButtonWithCallbacks **)Data_custom_val(v)))
#define Ui_color_button_val(v)                                                \
  (*((uiColorButtonWithCallbacks **)Data_custom_val(v)))
#define Ui_form_val(v) (*((uiFormWithCallbacks **)Data_custom_val(v)))
#define Ui_grid_val(v) (*((uiGridWithCallbacks **)Data_custom_val(v)))

typedef struct {
  uiMenu *menu;
} uiMenuWithCallbacks;

struct custom_operations caml_ui_menu_operations = {
    "uiMenu",
    custom_finalize_default,
    custom_compare_default,
    custom_hash_default,
    custom_serialize_default,
    custom_deserialize_default,
    custom_compare_ext_default,
    custom_fixed_length_default};

#define Ui_menu_val(v) (*((uiMenuWithCallbacks **)Data_custom_val(v)))

static value caml_ui_alloc_menu(uiMenu *menu) {
  if (menu == NULL)
    return Val_null;
  uiMenuWithCallbacks *wrapped = malloc(sizeof(uiMenuWithCallbacks));
  wrapped->menu = menu;
  value v =
      caml_alloc_custom(&caml_ui_menu_operations, sizeof(uiMenuWithCallbacks *),
                        0, 1);
  Ui_menu_val(v) = wrapped;
  return v;
}

typedef struct {
  uiMenuItem *menu_item;
  value on_clicked;
} uiMenuItemWithCallbacks;

struct custom_operations caml_ui_menu_item_operations = {
    "uiMenuItem",
    custom_finalize_default,
    custom_compare_default,
    custom_hash_default,
    custom_serialize_default,
    custom_deserialize_default,
    custom_compare_ext_default,
    custom_fixed_length_default};

#define Ui_menu_item_val(v)                                                   \
  (*((uiMenuItemWithCallbacks **)Data_custom_val(v)))

static value caml_ui_alloc_menu_item(uiMenuItem *menu_item) {
  if (menu_item == NULL)
    return Val_null;
  uiMenuItemWithCallbacks *wrapped = malloc(sizeof(uiMenuItemWithCallbacks));
  wrapped->menu_item = menu_item;
  Register_callback(wrapped->on_clicked);
  value v = caml_alloc_custom(&caml_ui_menu_item_operations,
                              sizeof(uiMenuItemWithCallbacks *), 0, 1);
  Ui_menu_item_val(v) = wrapped;
  return v;
}

static value caml_copy_ui_text(char *text) {
  CAMLparam0();
  CAMLlocal1(result);
  result = caml_copy_string(text);
  uiFreeText(text);
  CAMLreturn(result);
}

static value caml_copy_ui_text_or_null(char *text) {
  CAMLparam0();
  CAMLlocal1(result);
  if (text == NULL)
    CAMLreturn(Val_null);
  result = caml_copy_string(text);
  uiFreeText(text);
  CAMLreturn(Val_this(result));
}

static void caml_store_callback(value *root, value callback) {
  caml_modify_generational_global_root(root, callback);
}

typedef struct {
  value callback;
} uiCallbackData;

static uiCallbackData *caml_ui_callback_data(value callback) {
  uiCallbackData *data = malloc(sizeof(uiCallbackData));
  Register_callback(data->callback);
  caml_store_callback(&(data->callback), callback);
  return data;
}

static void caml_ui_unit_callback_impl(void *user_data) {
  uiCallbackData *data = (uiCallbackData *)user_data;
  caml_callback(data->callback, Val_unit);
}

static int caml_ui_bool_callback_impl(void *user_data) {
  uiCallbackData *data = (uiCallbackData *)user_data;
  return Bool_val(caml_callback(data->callback, Val_unit));
}

// Function bindings
// We only do bindings for functions that are not void -> void, those can
// directly be added as external.
// Callbacks must always be registered via the generational root.
// Make sure to copy and free text accessors.
// Do not worry about leaking closures for now.

// Top level

CAMLprim value caml_ui_init(value v_size) {
  CAMLparam1(v_size);
  size_t size = Nativeint_val(v_size);
  uiInitOptions init_options = {size};
  const char *result = uiInit(&init_options);
  CAMLreturn((result == NULL) ? Val_null : Val_this(caml_copy_string(result)));
}

CAMLprim value caml_ui_main_step(value v_wait) {
  return Val_bool(uiMainStep(Bool_val(v_wait)));
}

CAMLprim void caml_ui_queue_main(value v_callback) {
  CAMLparam1(v_callback);
  uiQueueMain(&caml_ui_unit_callback_impl, caml_ui_callback_data(v_callback));
  CAMLreturn0;
}

CAMLprim void caml_ui_timer(value v_milliseconds, value v_callback) {
  CAMLparam2(v_milliseconds, v_callback);
  uiTimer(Int_val(v_milliseconds), &caml_ui_bool_callback_impl,
          caml_ui_callback_data(v_callback));
  CAMLreturn0;
}

CAMLprim void caml_ui_on_should_quit(value v_callback) {
  CAMLparam1(v_callback);
  uiOnShouldQuit(&caml_ui_bool_callback_impl, caml_ui_callback_data(v_callback));
  CAMLreturn0;
}

// Window

CAMLprim value caml_ui_new_window(value v_title, value v_width, value v_height,
                                  value v_has_menubar) {
  CAMLparam4(v_title, v_width, v_height, v_has_menubar);
  const char *title = String_val(v_title);
  int width = Int_val(v_width);
  int height = Int_val(v_height);
  int has_menubar = Bool_val(v_has_menubar);
  uiWindow *window = uiNewWindow(title, width, height, has_menubar);

  if (window == NULL) {
    CAMLreturn(Val_null);
  } else {
    uiWindowWithCallbacks *window_with_callbacks =
        malloc(sizeof(uiWindowWithCallbacks));
    window_with_callbacks->window = window;
    Register_callback(window_with_callbacks->on_closing);
    value v_window = caml_alloc_custom(&caml_ui_window_operations,
                                       sizeof(uiWindowWithCallbacks *), 0, 1);
    Ui_window_val(v_window) = window_with_callbacks;
    CAMLreturn(v_window);
  }
}

static int uiWindowOnClosingImpl(uiWindow *_window, void *user_data) {
  return Val_bool(caml_callback(*((value *)user_data), Val_unit));
}

CAMLprim void caml_ui_window_on_closing(value v_window, value v_callback) {
  CAMLparam2(v_window, v_callback);
  uiWindowWithCallbacks *window = Ui_window_val(v_window);
  int had_callback = window->on_closing != Val_null;
  caml_store_callback(&(window->on_closing), v_callback);
  if (!had_callback)
    uiWindowOnClosing(window->window, &uiWindowOnClosingImpl,
                      (void *)&(window->on_closing));
  CAMLreturn0;
}

CAMLprim value caml_ui_window_title(value v_window) {
  CAMLparam1(v_window);
  CAMLreturn(caml_copy_ui_text(uiWindowTitle(Ui_window_val(v_window)->window)));
}

CAMLprim void caml_ui_window_set_title(value v_window, value v_title) {
  uiWindowSetTitle(Ui_window_val(v_window)->window, String_val(v_title));
}

CAMLprim value caml_ui_window_position(value v_window) {
  CAMLparam1(v_window);
  CAMLlocal1(result);
  int x;
  int y;
  uiWindowPosition(Ui_window_val(v_window)->window, &x, &y);
  result = caml_alloc_tuple(2);
  Store_field(result, 0, Val_int(x));
  Store_field(result, 1, Val_int(y));
  CAMLreturn(result);
}

CAMLprim void caml_ui_window_set_position(value v_window, value v_x,
                                          value v_y) {
  uiWindowSetPosition(Ui_window_val(v_window)->window, Int_val(v_x),
                      Int_val(v_y));
}

CAMLprim value caml_ui_window_content_size(value v_window) {
  CAMLparam1(v_window);
  CAMLlocal1(result);
  int width;
  int height;
  uiWindowContentSize(Ui_window_val(v_window)->window, &width, &height);
  result = caml_alloc_tuple(2);
  Store_field(result, 0, Val_int(width));
  Store_field(result, 1, Val_int(height));
  CAMLreturn(result);
}

CAMLprim void caml_ui_window_set_content_size(value v_window, value v_width,
                                              value v_height) {
  uiWindowSetContentSize(Ui_window_val(v_window)->window, Int_val(v_width),
                         Int_val(v_height));
}

CAMLprim value caml_ui_window_fullscreen(value v_window) {
  return Val_bool(uiWindowFullscreen(Ui_window_val(v_window)->window));
}

CAMLprim void caml_ui_window_set_fullscreen(value v_window, value v_fullscreen) {
  uiWindowSetFullscreen(Ui_window_val(v_window)->window,
                        Bool_val(v_fullscreen));
}

CAMLprim value caml_ui_window_focused(value v_window) {
  return Val_bool(uiWindowFocused(Ui_window_val(v_window)->window));
}

CAMLprim value caml_ui_window_borderless(value v_window) {
  return Val_bool(uiWindowBorderless(Ui_window_val(v_window)->window));
}

CAMLprim void caml_ui_window_set_borderless(value v_window,
                                            value v_borderless) {
  uiWindowSetBorderless(Ui_window_val(v_window)->window,
                        Bool_val(v_borderless));
}

CAMLprim void caml_ui_window_set_child(value v_window, value v_child) {
  uiWindowSetChild(Ui_window_val(v_window)->window, Ui_control_val(v_child));
}

CAMLprim value caml_ui_window_margined(value v_window) {
  return Val_bool(uiWindowMargined(Ui_window_val(v_window)->window));
}

CAMLprim void caml_ui_window_set_margined(value v_window, value v_margined) {
  uiWindowSetMargined(Ui_window_val(v_window)->window, Bool_val(v_margined));
}

CAMLprim value caml_ui_window_resizeable(value v_window) {
  return Val_bool(uiWindowResizeable(Ui_window_val(v_window)->window));
}

CAMLprim void caml_ui_window_set_resizeable(value v_window,
                                            value v_resizeable) {
  uiWindowSetResizeable(Ui_window_val(v_window)->window,
                        Bool_val(v_resizeable));
}

// Button

CAMLprim value caml_ui_new_button(value v_text) {
  CAMLparam1(v_text);
  const char *text = String_val(v_text);
  uiButton *button = uiNewButton(text);

  if (button == NULL) {
    CAMLreturn(Val_null);
  } else {
    uiButtonWithCallbacks *button_with_callbacks =
        malloc(sizeof(uiButtonWithCallbacks));
    button_with_callbacks->button = button;
    Register_callback(button_with_callbacks->on_clicked);
    value v_button = caml_alloc_custom(&caml_ui_button_operations,
                                       sizeof(uiButtonWithCallbacks *), 0, 1);
    Ui_button_val(v_button) = button_with_callbacks;
    CAMLreturn(v_button);
  }
}

static void uiButtonOnClickedImpl(uiButton *_button, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_button_text(value v_button) {
  CAMLparam1(v_button);
  CAMLreturn(caml_copy_ui_text(uiButtonText(Ui_button_val(v_button)->button)));
}

CAMLprim void caml_ui_button_set_text(value v_button, value v_text) {
  uiButtonSetText(Ui_button_val(v_button)->button, String_val(v_text));
}

CAMLprim void caml_ui_button_on_clicked(value v_button, value v_callback) {
  CAMLparam2(v_button, v_callback);
  uiButtonWithCallbacks *button = Ui_button_val(v_button);
  int had_callback = button->on_clicked != Val_null;
  caml_store_callback(&(button->on_clicked), v_callback);
  if (!had_callback)
    uiButtonOnClicked(button->button, &uiButtonOnClickedImpl,
                      (void *)&(button->on_clicked));
  CAMLreturn0;
}

// Box

CAMLprim value caml_ui_new_horizontal_box(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_box(uiNewHorizontalBox()));
}

CAMLprim value caml_ui_new_vertical_box(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_box(uiNewVerticalBox()));
}

CAMLprim void caml_ui_box_append(value v_box, value v_child,
                                 value v_stretchy) {
  uiBoxAppend(Ui_box_val(v_box)->control, Ui_control_val(v_child),
              Bool_val(v_stretchy));
}

CAMLprim value caml_ui_box_num_children(value v_box) {
  return Val_int(uiBoxNumChildren(Ui_box_val(v_box)->control));
}

CAMLprim void caml_ui_box_delete(value v_box, value v_index) {
  uiBoxDelete(Ui_box_val(v_box)->control, Int_val(v_index));
}

CAMLprim value caml_ui_box_padded(value v_box) {
  return Val_bool(uiBoxPadded(Ui_box_val(v_box)->control));
}

CAMLprim void caml_ui_box_set_padded(value v_box, value v_padded) {
  uiBoxSetPadded(Ui_box_val(v_box)->control, Bool_val(v_padded));
}

// Checkbox

CAMLprim value caml_ui_new_checkbox(value v_text) {
  CAMLparam1(v_text);
  CAMLlocal1(v_checkbox);
  v_checkbox = caml_ui_alloc_checkbox(uiNewCheckbox(String_val(v_text)));
  if (v_checkbox != Val_null)
    Register_callback(Ui_checkbox_val(v_checkbox)->on_toggled);
  CAMLreturn(v_checkbox);
}

static void uiCheckboxOnToggledImpl(uiCheckbox *_checkbox, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_checkbox_text(value v_checkbox) {
  CAMLparam1(v_checkbox);
  CAMLreturn(
      caml_copy_ui_text(uiCheckboxText(Ui_checkbox_val(v_checkbox)->control)));
}

CAMLprim void caml_ui_checkbox_set_text(value v_checkbox, value v_text) {
  uiCheckboxSetText(Ui_checkbox_val(v_checkbox)->control, String_val(v_text));
}

CAMLprim void caml_ui_checkbox_on_toggled(value v_checkbox, value v_callback) {
  CAMLparam2(v_checkbox, v_callback);
  uiCheckboxWithCallbacks *checkbox = Ui_checkbox_val(v_checkbox);
  int had_callback = checkbox->on_toggled != Val_null;
  caml_store_callback(&(checkbox->on_toggled), v_callback);
  if (!had_callback)
    uiCheckboxOnToggled(checkbox->control, &uiCheckboxOnToggledImpl,
                        (void *)&(checkbox->on_toggled));
  CAMLreturn0;
}

CAMLprim value caml_ui_checkbox_checked(value v_checkbox) {
  return Val_bool(uiCheckboxChecked(Ui_checkbox_val(v_checkbox)->control));
}

CAMLprim void caml_ui_checkbox_set_checked(value v_checkbox, value v_checked) {
  uiCheckboxSetChecked(Ui_checkbox_val(v_checkbox)->control,
                       Bool_val(v_checked));
}

// Entry

CAMLprim value caml_ui_new_entry(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_entry);
  v_entry = caml_ui_alloc_entry(uiNewEntry());
  if (v_entry != Val_null)
    Register_callback(Ui_entry_val(v_entry)->on_changed);
  CAMLreturn(v_entry);
}

CAMLprim value caml_ui_new_password_entry(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_entry);
  v_entry = caml_ui_alloc_entry(uiNewPasswordEntry());
  if (v_entry != Val_null)
    Register_callback(Ui_entry_val(v_entry)->on_changed);
  CAMLreturn(v_entry);
}

CAMLprim value caml_ui_new_search_entry(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_entry);
  v_entry = caml_ui_alloc_entry(uiNewSearchEntry());
  if (v_entry != Val_null)
    Register_callback(Ui_entry_val(v_entry)->on_changed);
  CAMLreturn(v_entry);
}

static void uiEntryOnChangedImpl(uiEntry *_entry, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_entry_text(value v_entry) {
  CAMLparam1(v_entry);
  CAMLreturn(caml_copy_ui_text(uiEntryText(Ui_entry_val(v_entry)->control)));
}

CAMLprim void caml_ui_entry_set_text(value v_entry, value v_text) {
  uiEntrySetText(Ui_entry_val(v_entry)->control, String_val(v_text));
}

CAMLprim void caml_ui_entry_on_changed(value v_entry, value v_callback) {
  CAMLparam2(v_entry, v_callback);
  uiEntryWithCallbacks *entry = Ui_entry_val(v_entry);
  int had_callback = entry->on_changed != Val_null;
  caml_store_callback(&(entry->on_changed), v_callback);
  if (!had_callback)
    uiEntryOnChanged(entry->control, &uiEntryOnChangedImpl,
                     (void *)&(entry->on_changed));
  CAMLreturn0;
}

CAMLprim value caml_ui_entry_read_only(value v_entry) {
  return Val_bool(uiEntryReadOnly(Ui_entry_val(v_entry)->control));
}

CAMLprim void caml_ui_entry_set_read_only(value v_entry, value v_read_only) {
  uiEntrySetReadOnly(Ui_entry_val(v_entry)->control, Bool_val(v_read_only));
}

// Label

CAMLprim value caml_ui_new_label(value v_text) {
  CAMLparam1(v_text);
  CAMLreturn(caml_ui_alloc_label(uiNewLabel(String_val(v_text))));
}

CAMLprim value caml_ui_label_text(value v_label) {
  CAMLparam1(v_label);
  CAMLreturn(caml_copy_ui_text(uiLabelText(Ui_label_val(v_label)->control)));
}

CAMLprim void caml_ui_label_set_text(value v_label, value v_text) {
  uiLabelSetText(Ui_label_val(v_label)->control, String_val(v_text));
}

// Tab

CAMLprim value caml_ui_new_tab(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_tab);
  v_tab = caml_ui_alloc_tab(uiNewTab());
  if (v_tab != Val_null)
    Register_callback(Ui_tab_val(v_tab)->on_selected);
  CAMLreturn(v_tab);
}

static void uiTabOnSelectedImpl(uiTab *_tab, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_tab_selected(value v_tab) {
  return Val_int(uiTabSelected(Ui_tab_val(v_tab)->control));
}

CAMLprim void caml_ui_tab_set_selected(value v_tab, value v_index) {
  uiTabSetSelected(Ui_tab_val(v_tab)->control, Int_val(v_index));
}

CAMLprim void caml_ui_tab_on_selected(value v_tab, value v_callback) {
  CAMLparam2(v_tab, v_callback);
  uiTabWithCallbacks *tab = Ui_tab_val(v_tab);
  int had_callback = tab->on_selected != Val_null;
  caml_store_callback(&(tab->on_selected), v_callback);
  if (!had_callback)
    uiTabOnSelected(tab->control, &uiTabOnSelectedImpl,
                    (void *)&(tab->on_selected));
  CAMLreturn0;
}

CAMLprim void caml_ui_tab_append(value v_tab, value v_name, value v_child) {
  uiTabAppend(Ui_tab_val(v_tab)->control, String_val(v_name),
              Ui_control_val(v_child));
}

CAMLprim void caml_ui_tab_insert_at(value v_tab, value v_name, value v_index,
                                    value v_child) {
  uiTabInsertAt(Ui_tab_val(v_tab)->control, String_val(v_name),
                Int_val(v_index), Ui_control_val(v_child));
}

CAMLprim void caml_ui_tab_delete(value v_tab, value v_index) {
  uiTabDelete(Ui_tab_val(v_tab)->control, Int_val(v_index));
}

CAMLprim value caml_ui_tab_num_pages(value v_tab) {
  return Val_int(uiTabNumPages(Ui_tab_val(v_tab)->control));
}

CAMLprim value caml_ui_tab_margined(value v_tab, value v_index) {
  return Val_bool(uiTabMargined(Ui_tab_val(v_tab)->control, Int_val(v_index)));
}

CAMLprim void caml_ui_tab_set_margined(value v_tab, value v_index,
                                       value v_margined) {
  uiTabSetMargined(Ui_tab_val(v_tab)->control, Int_val(v_index),
                   Bool_val(v_margined));
}

// Group

CAMLprim value caml_ui_new_group(value v_title) {
  CAMLparam1(v_title);
  CAMLreturn(caml_ui_alloc_group(uiNewGroup(String_val(v_title))));
}

CAMLprim value caml_ui_group_title(value v_group) {
  CAMLparam1(v_group);
  CAMLreturn(caml_copy_ui_text(uiGroupTitle(Ui_group_val(v_group)->control)));
}

CAMLprim void caml_ui_group_set_title(value v_group, value v_title) {
  uiGroupSetTitle(Ui_group_val(v_group)->control, String_val(v_title));
}

CAMLprim void caml_ui_group_set_child(value v_group, value v_child) {
  uiGroupSetChild(Ui_group_val(v_group)->control, Ui_control_val(v_child));
}

CAMLprim value caml_ui_group_margined(value v_group) {
  return Val_bool(uiGroupMargined(Ui_group_val(v_group)->control));
}

CAMLprim void caml_ui_group_set_margined(value v_group, value v_margined) {
  uiGroupSetMargined(Ui_group_val(v_group)->control, Bool_val(v_margined));
}

// Spinbox

CAMLprim value caml_ui_new_spinbox(value v_min, value v_max) {
  CAMLparam2(v_min, v_max);
  CAMLlocal1(v_spinbox);
  v_spinbox = caml_ui_alloc_spinbox(uiNewSpinbox(Int_val(v_min), Int_val(v_max)));
  if (v_spinbox != Val_null)
    Register_callback(Ui_spinbox_val(v_spinbox)->on_changed);
  CAMLreturn(v_spinbox);
}

static void uiSpinboxOnChangedImpl(uiSpinbox *_spinbox, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_spinbox_value(value v_spinbox) {
  return Val_int(uiSpinboxValue(Ui_spinbox_val(v_spinbox)->control));
}

CAMLprim void caml_ui_spinbox_set_value(value v_spinbox, value v_value) {
  uiSpinboxSetValue(Ui_spinbox_val(v_spinbox)->control, Int_val(v_value));
}

CAMLprim void caml_ui_spinbox_on_changed(value v_spinbox, value v_callback) {
  CAMLparam2(v_spinbox, v_callback);
  uiSpinboxWithCallbacks *spinbox = Ui_spinbox_val(v_spinbox);
  int had_callback = spinbox->on_changed != Val_null;
  caml_store_callback(&(spinbox->on_changed), v_callback);
  if (!had_callback)
    uiSpinboxOnChanged(spinbox->control, &uiSpinboxOnChangedImpl,
                       (void *)&(spinbox->on_changed));
  CAMLreturn0;
}

// Slider

CAMLprim value caml_ui_new_slider(value v_min, value v_max) {
  CAMLparam2(v_min, v_max);
  CAMLlocal1(v_slider);
  v_slider = caml_ui_alloc_slider(uiNewSlider(Int_val(v_min), Int_val(v_max)));
  if (v_slider != Val_null) {
    Register_callback(Ui_slider_val(v_slider)->on_changed);
    Register_callback(Ui_slider_val(v_slider)->on_released);
  }
  CAMLreturn(v_slider);
}

static void uiSliderOnChangedImpl(uiSlider *_slider, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

static void uiSliderOnReleasedImpl(uiSlider *_slider, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_slider_value(value v_slider) {
  return Val_int(uiSliderValue(Ui_slider_val(v_slider)->control));
}

CAMLprim void caml_ui_slider_set_value(value v_slider, value v_value) {
  uiSliderSetValue(Ui_slider_val(v_slider)->control, Int_val(v_value));
}

CAMLprim value caml_ui_slider_has_tool_tip(value v_slider) {
  return Val_bool(uiSliderHasToolTip(Ui_slider_val(v_slider)->control));
}

CAMLprim void caml_ui_slider_set_has_tool_tip(value v_slider,
                                              value v_has_tool_tip) {
  uiSliderSetHasToolTip(Ui_slider_val(v_slider)->control,
                        Bool_val(v_has_tool_tip));
}

CAMLprim void caml_ui_slider_on_changed(value v_slider, value v_callback) {
  CAMLparam2(v_slider, v_callback);
  uiSliderWithCallbacks *slider = Ui_slider_val(v_slider);
  int had_callback = slider->on_changed != Val_null;
  caml_store_callback(&(slider->on_changed), v_callback);
  if (!had_callback)
    uiSliderOnChanged(slider->control, &uiSliderOnChangedImpl,
                      (void *)&(slider->on_changed));
  CAMLreturn0;
}

CAMLprim void caml_ui_slider_on_released(value v_slider, value v_callback) {
  CAMLparam2(v_slider, v_callback);
  uiSliderWithCallbacks *slider = Ui_slider_val(v_slider);
  int had_callback = slider->on_released != Val_null;
  caml_store_callback(&(slider->on_released), v_callback);
  if (!had_callback)
    uiSliderOnReleased(slider->control, &uiSliderOnReleasedImpl,
                       (void *)&(slider->on_released));
  CAMLreturn0;
}

CAMLprim void caml_ui_slider_set_range(value v_slider, value v_min,
                                       value v_max) {
  uiSliderSetRange(Ui_slider_val(v_slider)->control, Int_val(v_min),
                   Int_val(v_max));
}

// Progress bar and separators

CAMLprim value caml_ui_new_progress_bar(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_progress_bar(uiNewProgressBar()));
}

CAMLprim value caml_ui_progress_bar_value(value v_progress_bar) {
  return Val_int(uiProgressBarValue(Ui_progress_bar_val(v_progress_bar)->control));
}

CAMLprim void caml_ui_progress_bar_set_value(value v_progress_bar,
                                             value v_value) {
  uiProgressBarSetValue(Ui_progress_bar_val(v_progress_bar)->control,
                        Int_val(v_value));
}

CAMLprim value caml_ui_new_horizontal_separator(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_separator(uiNewHorizontalSeparator()));
}

CAMLprim value caml_ui_new_vertical_separator(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_separator(uiNewVerticalSeparator()));
}

// Combobox

CAMLprim value caml_ui_new_combobox(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_combobox);
  v_combobox = caml_ui_alloc_combobox(uiNewCombobox());
  if (v_combobox != Val_null)
    Register_callback(Ui_combobox_val(v_combobox)->on_selected);
  CAMLreturn(v_combobox);
}

static void uiComboboxOnSelectedImpl(uiCombobox *_combobox, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim void caml_ui_combobox_append(value v_combobox, value v_text) {
  uiComboboxAppend(Ui_combobox_val(v_combobox)->control, String_val(v_text));
}

CAMLprim void caml_ui_combobox_insert_at(value v_combobox, value v_index,
                                         value v_text) {
  uiComboboxInsertAt(Ui_combobox_val(v_combobox)->control, Int_val(v_index),
                     String_val(v_text));
}

CAMLprim void caml_ui_combobox_delete(value v_combobox, value v_index) {
  uiComboboxDelete(Ui_combobox_val(v_combobox)->control, Int_val(v_index));
}

CAMLprim void caml_ui_combobox_clear(value v_combobox) {
  uiComboboxClear(Ui_combobox_val(v_combobox)->control);
}

CAMLprim value caml_ui_combobox_num_items(value v_combobox) {
  return Val_int(uiComboboxNumItems(Ui_combobox_val(v_combobox)->control));
}

CAMLprim value caml_ui_combobox_selected(value v_combobox) {
  return Val_int(uiComboboxSelected(Ui_combobox_val(v_combobox)->control));
}

CAMLprim void caml_ui_combobox_set_selected(value v_combobox, value v_index) {
  uiComboboxSetSelected(Ui_combobox_val(v_combobox)->control, Int_val(v_index));
}

CAMLprim void caml_ui_combobox_on_selected(value v_combobox, value v_callback) {
  CAMLparam2(v_combobox, v_callback);
  uiComboboxWithCallbacks *combobox = Ui_combobox_val(v_combobox);
  int had_callback = combobox->on_selected != Val_null;
  caml_store_callback(&(combobox->on_selected), v_callback);
  if (!had_callback)
    uiComboboxOnSelected(combobox->control, &uiComboboxOnSelectedImpl,
                         (void *)&(combobox->on_selected));
  CAMLreturn0;
}

// Editable combobox

CAMLprim value caml_ui_new_editable_combobox(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_combobox);
  v_combobox = caml_ui_alloc_editable_combobox(uiNewEditableCombobox());
  if (v_combobox != Val_null)
    Register_callback(Ui_editable_combobox_val(v_combobox)->on_changed);
  CAMLreturn(v_combobox);
}

static void uiEditableComboboxOnChangedImpl(uiEditableCombobox *_combobox,
                                            void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim void caml_ui_editable_combobox_append(value v_combobox,
                                               value v_text) {
  uiEditableComboboxAppend(Ui_editable_combobox_val(v_combobox)->control,
                           String_val(v_text));
}

CAMLprim value caml_ui_editable_combobox_text(value v_combobox) {
  CAMLparam1(v_combobox);
  CAMLreturn(caml_copy_ui_text(
      uiEditableComboboxText(Ui_editable_combobox_val(v_combobox)->control)));
}

CAMLprim void caml_ui_editable_combobox_set_text(value v_combobox,
                                                 value v_text) {
  uiEditableComboboxSetText(Ui_editable_combobox_val(v_combobox)->control,
                            String_val(v_text));
}

CAMLprim void caml_ui_editable_combobox_on_changed(value v_combobox,
                                                   value v_callback) {
  CAMLparam2(v_combobox, v_callback);
  uiEditableComboboxWithCallbacks *combobox =
      Ui_editable_combobox_val(v_combobox);
  int had_callback = combobox->on_changed != Val_null;
  caml_store_callback(&(combobox->on_changed), v_callback);
  if (!had_callback)
    uiEditableComboboxOnChanged(combobox->control,
                                &uiEditableComboboxOnChangedImpl,
                                (void *)&(combobox->on_changed));
  CAMLreturn0;
}

// Radio buttons

CAMLprim value caml_ui_new_radio_buttons(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_radio_buttons);
  v_radio_buttons = caml_ui_alloc_radio_buttons(uiNewRadioButtons());
  if (v_radio_buttons != Val_null)
    Register_callback(Ui_radio_buttons_val(v_radio_buttons)->on_selected);
  CAMLreturn(v_radio_buttons);
}

static void uiRadioButtonsOnSelectedImpl(uiRadioButtons *_radio_buttons,
                                         void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim void caml_ui_radio_buttons_append(value v_radio_buttons,
                                           value v_text) {
  uiRadioButtonsAppend(Ui_radio_buttons_val(v_radio_buttons)->control,
                       String_val(v_text));
}

CAMLprim value caml_ui_radio_buttons_selected(value v_radio_buttons) {
  return Val_int(
      uiRadioButtonsSelected(Ui_radio_buttons_val(v_radio_buttons)->control));
}

CAMLprim void caml_ui_radio_buttons_set_selected(value v_radio_buttons,
                                                 value v_index) {
  uiRadioButtonsSetSelected(Ui_radio_buttons_val(v_radio_buttons)->control,
                            Int_val(v_index));
}

CAMLprim void caml_ui_radio_buttons_on_selected(value v_radio_buttons,
                                                value v_callback) {
  CAMLparam2(v_radio_buttons, v_callback);
  uiRadioButtonsWithCallbacks *radio_buttons =
      Ui_radio_buttons_val(v_radio_buttons);
  int had_callback = radio_buttons->on_selected != Val_null;
  caml_store_callback(&(radio_buttons->on_selected), v_callback);
  if (!had_callback)
    uiRadioButtonsOnSelected(radio_buttons->control,
                             &uiRadioButtonsOnSelectedImpl,
                             (void *)&(radio_buttons->on_selected));
  CAMLreturn0;
}

// Date/time picker

static value caml_copy_tm(struct tm *time) {
  CAMLparam0();
  CAMLlocal1(result);
  result = caml_alloc_tuple(9);
  Store_field(result, 0, Val_int(time->tm_sec));
  Store_field(result, 1, Val_int(time->tm_min));
  Store_field(result, 2, Val_int(time->tm_hour));
  Store_field(result, 3, Val_int(time->tm_mday));
  Store_field(result, 4, Val_int(time->tm_mon));
  Store_field(result, 5, Val_int(time->tm_year));
  Store_field(result, 6, Val_int(time->tm_wday));
  Store_field(result, 7, Val_int(time->tm_yday));
  Store_field(result, 8, Val_int(time->tm_isdst));
  CAMLreturn(result);
}

CAMLprim value caml_ui_new_date_time_picker(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_picker);
  v_picker = caml_ui_alloc_date_time_picker(uiNewDateTimePicker());
  if (v_picker != Val_null)
    Register_callback(Ui_date_time_picker_val(v_picker)->on_changed);
  CAMLreturn(v_picker);
}

CAMLprim value caml_ui_new_date_picker(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_picker);
  v_picker = caml_ui_alloc_date_time_picker(uiNewDatePicker());
  if (v_picker != Val_null)
    Register_callback(Ui_date_time_picker_val(v_picker)->on_changed);
  CAMLreturn(v_picker);
}

CAMLprim value caml_ui_new_time_picker(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_picker);
  v_picker = caml_ui_alloc_date_time_picker(uiNewTimePicker());
  if (v_picker != Val_null)
    Register_callback(Ui_date_time_picker_val(v_picker)->on_changed);
  CAMLreturn(v_picker);
}

static void uiDateTimePickerOnChangedImpl(uiDateTimePicker *_picker,
                                          void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_date_time_picker_time(value v_picker) {
  CAMLparam1(v_picker);
  struct tm time;
  uiDateTimePickerTime(Ui_date_time_picker_val(v_picker)->control, &time);
  CAMLreturn(caml_copy_tm(&time));
}

CAMLprim void caml_ui_date_time_picker_set_time(value v_picker, value v_time) {
  struct tm time;
  time.tm_sec = Int_val(Field(v_time, 0));
  time.tm_min = Int_val(Field(v_time, 1));
  time.tm_hour = Int_val(Field(v_time, 2));
  time.tm_mday = Int_val(Field(v_time, 3));
  time.tm_mon = Int_val(Field(v_time, 4));
  time.tm_year = Int_val(Field(v_time, 5));
  time.tm_wday = Int_val(Field(v_time, 6));
  time.tm_yday = Int_val(Field(v_time, 7));
  time.tm_isdst = Int_val(Field(v_time, 8));
  uiDateTimePickerSetTime(Ui_date_time_picker_val(v_picker)->control, &time);
}

CAMLprim void caml_ui_date_time_picker_on_changed(value v_picker,
                                                  value v_callback) {
  CAMLparam2(v_picker, v_callback);
  uiDateTimePickerWithCallbacks *picker = Ui_date_time_picker_val(v_picker);
  int had_callback = picker->on_changed != Val_null;
  caml_store_callback(&(picker->on_changed), v_callback);
  if (!had_callback)
    uiDateTimePickerOnChanged(picker->control, &uiDateTimePickerOnChangedImpl,
                              (void *)&(picker->on_changed));
  CAMLreturn0;
}

// Multiline entry

CAMLprim value caml_ui_new_multiline_entry(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_entry);
  v_entry = caml_ui_alloc_multiline_entry(uiNewMultilineEntry());
  if (v_entry != Val_null)
    Register_callback(Ui_multiline_entry_val(v_entry)->on_changed);
  CAMLreturn(v_entry);
}

CAMLprim value caml_ui_new_non_wrapping_multiline_entry(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_entry);
  v_entry = caml_ui_alloc_multiline_entry(uiNewNonWrappingMultilineEntry());
  if (v_entry != Val_null)
    Register_callback(Ui_multiline_entry_val(v_entry)->on_changed);
  CAMLreturn(v_entry);
}

static void uiMultilineEntryOnChangedImpl(uiMultilineEntry *_entry,
                                          void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_multiline_entry_text(value v_entry) {
  CAMLparam1(v_entry);
  CAMLreturn(caml_copy_ui_text(
      uiMultilineEntryText(Ui_multiline_entry_val(v_entry)->control)));
}

CAMLprim void caml_ui_multiline_entry_set_text(value v_entry, value v_text) {
  uiMultilineEntrySetText(Ui_multiline_entry_val(v_entry)->control,
                          String_val(v_text));
}

CAMLprim void caml_ui_multiline_entry_append(value v_entry, value v_text) {
  uiMultilineEntryAppend(Ui_multiline_entry_val(v_entry)->control,
                         String_val(v_text));
}

CAMLprim void caml_ui_multiline_entry_on_changed(value v_entry,
                                                 value v_callback) {
  CAMLparam2(v_entry, v_callback);
  uiMultilineEntryWithCallbacks *entry = Ui_multiline_entry_val(v_entry);
  int had_callback = entry->on_changed != Val_null;
  caml_store_callback(&(entry->on_changed), v_callback);
  if (!had_callback)
    uiMultilineEntryOnChanged(entry->control, &uiMultilineEntryOnChangedImpl,
                              (void *)&(entry->on_changed));
  CAMLreturn0;
}

CAMLprim value caml_ui_multiline_entry_read_only(value v_entry) {
  return Val_bool(uiMultilineEntryReadOnly(Ui_multiline_entry_val(v_entry)->control));
}

CAMLprim void caml_ui_multiline_entry_set_read_only(value v_entry,
                                                    value v_read_only) {
  uiMultilineEntrySetReadOnly(Ui_multiline_entry_val(v_entry)->control,
                              Bool_val(v_read_only));
}

// Font and color buttons

CAMLprim value caml_ui_new_font_button(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_button);
  v_button = caml_ui_alloc_font_button(uiNewFontButton());
  if (v_button != Val_null)
    Register_callback(Ui_font_button_val(v_button)->on_changed);
  CAMLreturn(v_button);
}

static void uiFontButtonOnChangedImpl(uiFontButton *_button, void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_font_button_font(value v_button) {
  CAMLparam1(v_button);
  CAMLlocal1(result);
  uiFontDescriptor desc;
  uiFontButtonFont(Ui_font_button_val(v_button)->control, &desc);
  result = caml_alloc_tuple(5);
  Store_field(result, 0, caml_copy_string(desc.Family));
  Store_field(result, 1, caml_copy_double(desc.Size));
  Store_field(result, 2, Val_int(desc.Weight));
  Store_field(result, 3, Val_int(desc.Italic));
  Store_field(result, 4, Val_int(desc.Stretch));
  uiFreeFontButtonFont(&desc);
  CAMLreturn(result);
}

CAMLprim void caml_ui_font_button_on_changed(value v_button,
                                             value v_callback) {
  CAMLparam2(v_button, v_callback);
  uiFontButtonWithCallbacks *button = Ui_font_button_val(v_button);
  int had_callback = button->on_changed != Val_null;
  caml_store_callback(&(button->on_changed), v_callback);
  if (!had_callback)
    uiFontButtonOnChanged(button->control, &uiFontButtonOnChangedImpl,
                          (void *)&(button->on_changed));
  CAMLreturn0;
}

CAMLprim value caml_ui_new_color_button(value v_unit) {
  CAMLparam1(v_unit);
  CAMLlocal1(v_button);
  v_button = caml_ui_alloc_color_button(uiNewColorButton());
  if (v_button != Val_null)
    Register_callback(Ui_color_button_val(v_button)->on_changed);
  CAMLreturn(v_button);
}

static void uiColorButtonOnChangedImpl(uiColorButton *_button,
                                       void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim value caml_ui_color_button_color(value v_button) {
  CAMLparam1(v_button);
  CAMLlocal1(result);
  double r;
  double g;
  double b;
  double a;
  uiColorButtonColor(Ui_color_button_val(v_button)->control, &r, &g, &b, &a);
  result = caml_alloc_tuple(4);
  Store_field(result, 0, caml_copy_double(r));
  Store_field(result, 1, caml_copy_double(g));
  Store_field(result, 2, caml_copy_double(b));
  Store_field(result, 3, caml_copy_double(a));
  CAMLreturn(result);
}

CAMLprim void caml_ui_color_button_set_color(value v_button, value v_r,
                                             value v_g, value v_b, value v_a) {
  uiColorButtonSetColor(Ui_color_button_val(v_button)->control,
                        Double_val(v_r), Double_val(v_g), Double_val(v_b),
                        Double_val(v_a));
}

CAMLprim void caml_ui_color_button_on_changed(value v_button,
                                              value v_callback) {
  CAMLparam2(v_button, v_callback);
  uiColorButtonWithCallbacks *button = Ui_color_button_val(v_button);
  int had_callback = button->on_changed != Val_null;
  caml_store_callback(&(button->on_changed), v_callback);
  if (!had_callback)
    uiColorButtonOnChanged(button->control, &uiColorButtonOnChangedImpl,
                           (void *)&(button->on_changed));
  CAMLreturn0;
}

// Form and grid

CAMLprim value caml_ui_new_form(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_form(uiNewForm()));
}

CAMLprim void caml_ui_form_append(value v_form, value v_label, value v_child,
                                  value v_stretchy) {
  uiFormAppend(Ui_form_val(v_form)->control, String_val(v_label),
               Ui_control_val(v_child), Bool_val(v_stretchy));
}

CAMLprim value caml_ui_form_num_children(value v_form) {
  return Val_int(uiFormNumChildren(Ui_form_val(v_form)->control));
}

CAMLprim void caml_ui_form_delete(value v_form, value v_index) {
  uiFormDelete(Ui_form_val(v_form)->control, Int_val(v_index));
}

CAMLprim value caml_ui_form_padded(value v_form) {
  return Val_bool(uiFormPadded(Ui_form_val(v_form)->control));
}

CAMLprim void caml_ui_form_set_padded(value v_form, value v_padded) {
  uiFormSetPadded(Ui_form_val(v_form)->control, Bool_val(v_padded));
}

CAMLprim value caml_ui_new_grid(value v_unit) {
  CAMLparam1(v_unit);
  CAMLreturn(caml_ui_alloc_grid(uiNewGrid()));
}

CAMLprim void caml_ui_grid_append(value v_grid, value v_child, value v_params) {
  uiGridAppend(Ui_grid_val(v_grid)->control, Ui_control_val(v_child),
               Int_val(Field(v_params, 0)), Int_val(Field(v_params, 1)),
               Int_val(Field(v_params, 2)), Int_val(Field(v_params, 3)),
               Bool_val(Field(v_params, 4)), Int_val(Field(v_params, 5)),
               Bool_val(Field(v_params, 6)), Int_val(Field(v_params, 7)));
}

CAMLprim void caml_ui_grid_insert_at(value v_grid, value v_child,
                                     value v_existing, value v_params) {
  uiGridInsertAt(Ui_grid_val(v_grid)->control, Ui_control_val(v_child),
                 Ui_control_val(v_existing), Int_val(Field(v_params, 0)),
                 Int_val(Field(v_params, 1)), Int_val(Field(v_params, 2)),
                 Bool_val(Field(v_params, 3)), Int_val(Field(v_params, 4)),
                 Bool_val(Field(v_params, 5)), Int_val(Field(v_params, 6)));
}

CAMLprim value caml_ui_grid_padded(value v_grid) {
  return Val_bool(uiGridPadded(Ui_grid_val(v_grid)->control));
}

CAMLprim void caml_ui_grid_set_padded(value v_grid, value v_padded) {
  uiGridSetPadded(Ui_grid_val(v_grid)->control, Bool_val(v_padded));
}

// Menu and dialogs

CAMLprim value caml_ui_new_menu(value v_name) {
  CAMLparam1(v_name);
  CAMLreturn(caml_ui_alloc_menu(uiNewMenu(String_val(v_name))));
}

CAMLprim value caml_ui_menu_append_item(value v_menu, value v_name) {
  CAMLparam2(v_menu, v_name);
  CAMLreturn(caml_ui_alloc_menu_item(
      uiMenuAppendItem(Ui_menu_val(v_menu)->menu, String_val(v_name))));
}

CAMLprim value caml_ui_menu_append_check_item(value v_menu, value v_name) {
  CAMLparam2(v_menu, v_name);
  CAMLreturn(caml_ui_alloc_menu_item(
      uiMenuAppendCheckItem(Ui_menu_val(v_menu)->menu, String_val(v_name))));
}

CAMLprim value caml_ui_menu_append_quit_item(value v_menu) {
  CAMLparam1(v_menu);
  CAMLreturn(caml_ui_alloc_menu_item(
      uiMenuAppendQuitItem(Ui_menu_val(v_menu)->menu)));
}

CAMLprim value caml_ui_menu_append_preferences_item(value v_menu) {
  CAMLparam1(v_menu);
  CAMLreturn(caml_ui_alloc_menu_item(
      uiMenuAppendPreferencesItem(Ui_menu_val(v_menu)->menu)));
}

CAMLprim value caml_ui_menu_append_about_item(value v_menu) {
  CAMLparam1(v_menu);
  CAMLreturn(caml_ui_alloc_menu_item(
      uiMenuAppendAboutItem(Ui_menu_val(v_menu)->menu)));
}

CAMLprim void caml_ui_menu_append_separator(value v_menu) {
  uiMenuAppendSeparator(Ui_menu_val(v_menu)->menu);
}

static void uiMenuItemOnClickedImpl(uiMenuItem *_item, uiWindow *_window,
                                    void *user_data) {
  caml_callback(*((value *)user_data), Val_unit);
}

CAMLprim void caml_ui_menu_item_enable(value v_item) {
  uiMenuItemEnable(Ui_menu_item_val(v_item)->menu_item);
}

CAMLprim void caml_ui_menu_item_disable(value v_item) {
  uiMenuItemDisable(Ui_menu_item_val(v_item)->menu_item);
}

CAMLprim void caml_ui_menu_item_on_clicked(value v_item, value v_callback) {
  CAMLparam2(v_item, v_callback);
  uiMenuItemWithCallbacks *item = Ui_menu_item_val(v_item);
  int had_callback = item->on_clicked != Val_null;
  caml_store_callback(&(item->on_clicked), v_callback);
  if (!had_callback)
    uiMenuItemOnClicked(item->menu_item, &uiMenuItemOnClickedImpl,
                        (void *)&(item->on_clicked));
  CAMLreturn0;
}

CAMLprim value caml_ui_menu_item_checked(value v_item) {
  return Val_bool(uiMenuItemChecked(Ui_menu_item_val(v_item)->menu_item));
}

CAMLprim void caml_ui_menu_item_set_checked(value v_item, value v_checked) {
  uiMenuItemSetChecked(Ui_menu_item_val(v_item)->menu_item,
                       Bool_val(v_checked));
}

CAMLprim value caml_ui_open_file(value v_window) {
  CAMLparam1(v_window);
  CAMLreturn(caml_copy_ui_text_or_null(
      uiOpenFile(Ui_window_val(v_window)->window)));
}

CAMLprim value caml_ui_open_folder(value v_window) {
  CAMLparam1(v_window);
  CAMLreturn(caml_copy_ui_text_or_null(
      uiOpenFolder(Ui_window_val(v_window)->window)));
}

CAMLprim value caml_ui_save_file(value v_window) {
  CAMLparam1(v_window);
  CAMLreturn(caml_copy_ui_text_or_null(
      uiSaveFile(Ui_window_val(v_window)->window)));
}

CAMLprim void caml_ui_msg_box(value v_window, value v_title,
                              value v_description) {
  uiMsgBox(Ui_window_val(v_window)->window, String_val(v_title),
           String_val(v_description));
}

CAMLprim void caml_ui_msg_box_error(value v_window, value v_title,
                                    value v_description) {
  uiMsgBoxError(Ui_window_val(v_window)->window, String_val(v_title),
                String_val(v_description));
}

// Control

void caml_ui_control_show(value v_control) {
  uiControlShow(Ui_control_val(v_control));
}

void caml_ui_control_destroy(value v_control) {
  uiControlDestroy(Ui_control_val(v_control));
}

value caml_ui_control_toplevel(value v_control) {
  return Val_bool(uiControlToplevel(Ui_control_val(v_control)));
}

value caml_ui_control_visible(value v_control) {
  return Val_bool(uiControlVisible(Ui_control_val(v_control)));
}

void caml_ui_control_hide(value v_control) {
  uiControlHide(Ui_control_val(v_control));
}

value caml_ui_control_enabled(value v_control) {
  return Val_bool(uiControlEnabled(Ui_control_val(v_control)));
}

void caml_ui_control_enable(value v_control) {
  uiControlEnable(Ui_control_val(v_control));
}

void caml_ui_control_disable(value v_control) {
  uiControlDisable(Ui_control_val(v_control));
}

value caml_ui_control_enabled_to_user(value v_control) {
  return Val_bool(uiControlEnabledToUser(Ui_control_val(v_control)));
}
