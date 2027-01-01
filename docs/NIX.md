# Optional Nix packaging and QA

The flake provides an opt-in Nix setup for Linux x86_64. It builds the unsigned XPI from this repository, uses the Nixpkgs Piper 1.8.0 CPU runtime with unused HTTP, alignment, Japanese, and training extras disabled, and pins the `en_US-amy-low` voice model plus its metadata by hash.

The flake is a development integration. It does not change the project’s 94% evidence-backed roadmap status or claim final real-browser acceptance.

## QA shell

Enter the shell from a checkout:

    nix develop

It provides Firefox Developer Edition, geckodriver, Python, Node.js, FFmpeg, the CPU-only Piper runtime, the native-host launcher, and the Amy Low voice. The voice ONNX file is about 63 MB. Nix stores it and its metadata read-only.

Build an unsigned XPI and check the packaged voice/runtime with the host’s self-test:

    python3 tools/build_xpi.py --output /tmp/firefox-tts-unsigned.xpi
    firefox-tts-piper-native-host --self-test en_US-amy-low

For manual browser checks, load the checkout’s manifest through Firefox Developer Edition’s `about:debugging`. Use a disposable profile for automation; do not run browser automation against an everyday profile.

## Home Manager module

Add the repository as a flake input and have it follow the system’s nixpkgs input:

    firefox-tts = {
      url = "github:sguzman/firefox-tts";
      inputs.nixpkgs.follows = "nixpkgs";
    };

Import the module for the Home Manager user and enable it:

    home-manager.users.sguzman = {
      imports = [ inputs.firefox-tts.homeManagerModules.default ];
      programs.firefox-tts.enable = true;
    };

The module targets the `dev-edition-default` profile by default. Set `programs.firefox-tts.profile` to another Home Manager profile name when needed. It installs the XPI and a Firefox Native Messaging manifest that points to the Nix-store host, sets the pinned Amy Low voice directory, and disables Firefox’s extension-signature requirement for that profile. Piper always loads with CUDA disabled. The extension’s pronunciation configuration remains in its normal Firefox TTS data directory.

The flake input is locked in the consuming system’s `flake.lock`. Importing the module is opt-in; it does not modify an Edge profile, Edge pronunciation data, or any existing voice model.
