# orion-nix

Unofficial Nix flake for the [Orion](https://orion.ps) RSPS client on NixOS.
Not affiliated with Orion or RuneLite. I made it for myself; use it if it helps.

It wraps the official `Orion.jar` launcher with JDK 11 and the X11/OpenGL/audio
libs. The real client and game cache are downloaded on first launch and live in
`~/.local/share/orion/.orion`, not `~/.orion`. Set `ORION_HOME=/some/dir` to
move that (no spaces, `JAVA_TOOL_OPTIONS` can't handle them).

## Run

```sh
nix run .
```

## Install

Add the repo as an input in your NixOS flake:

```nix
inputs.orion.url = "github:TerjeLafton/orion-nix";
inputs.orion.inputs.nixpkgs.follows = "nixpkgs";
```

and enable it:

```nix
imports = [ inputs.orion.nixosModules.default ];
programs.orion.enable = true;
```

`homeManagerModules.default` works the same way for home-manager.

## Updating

The launcher jar is pinned by hash. When Orion replaces it:

```sh
./update.sh
```

That re-pins `flake.nix` and bumps the version. Client and cache updates happen
by themselves at launch.

## Notes

- x86_64-linux only.
- `Picked up JAVA_TOOL_OPTIONS: -Duser.home=...` on stderr is normal.
- GL issues: check `hardware.graphics.enable`, or try `LIBGL_ALWAYS_SOFTWARE=1`.
  Wayland runs through XWayland.
- Scaling: `ORION_JAVA_OPTS="-Dsun.java2d.uiScale=2" orion`.
- Logs: `~/.local/share/orion/.orion/logs/client.log`.

The client is proprietary software from orion.ps; this flake only packages it.
