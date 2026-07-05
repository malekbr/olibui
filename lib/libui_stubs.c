#include "ui.h"
#include <caml/alloc.h>
#include <caml/callback.h>
#include <caml/custom.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>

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
  caml_modify_generational_global_root(&(window->on_closing),
                                       Val_this(v_callback));
  if (!had_callback)
    uiWindowOnClosing(window->window, &uiWindowOnClosingImpl,
                      (void *)&(window->on_closing));
  CAMLreturn0;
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

// Control

void caml_ui_control_show(value v_control) {
  uiControlShow(Ui_control_val(v_control));
}
