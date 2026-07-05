open! Core
module C = Configurator.V1

let profile = ref "debug"

let set_profile = function
  | "release" -> profile := "release"
  | _ -> ()
;;

let meson t =
  match C.which t "meson" with
  | None -> C.die "meson not found"
  | Some meson -> meson
;;

let ninja t =
  match C.which t "ninja" with
  | None -> C.die "ninja not found"
  | Some meson -> meson
;;

let run t command args =
  match C.Process.run t ~dir:"libui" command args with
  | { exit_code = 0; _ } -> ()
  | { exit_code; stderr; _ } ->
    C.die
      "%s failed with exit code %d; stderr: %s"
      (String.concat ~sep:" " (command :: args))
      exit_code
      stderr
;;

let build t =
  let meson = meson t in
  let ninja = ninja t in
  run
    t
    meson
    [ "--prefix"
    ; Stdlib.Sys.getcwd () ^ "/libui/built"
    ; "--reconfigure"
    ; "--buildtype"
    ; !profile
    ; "--default-library=static"
    ; "build"
    ];
  run t ninja [ "-C"; "build"; "install" ];
  ()
;;

(* {v
let run () =
  meson
    setup
    build
  --prefix
    %{workspace_root}/vendor/libui/built
  --reconfigure
  --buildtype=%{env:BUILD_MODE=debug}
               --default-library=static)
(run ninja -C build install)))
   v} *)

let () =
  C.main
    ~args:[ "--profile", String set_profile, "<release|dev> The build profile" ]
    ~name:"build libui"
    build
;;
