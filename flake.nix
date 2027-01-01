{
  description = "Firefox TTS with a CPU-only Piper runtime, pinned Amy Low voice, and QA shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      # Nixpkgs packages Piper as an application. Mark it as a Python
      # module so withPackages adds the piper import to site-packages.
      piperModule = pkgs.python3Packages.toPythonModule
        (pkgs.piper-tts.override {
          withAlignment = false;
          withHTTP = false;
          withJapanese = false;
          withTrain = false;
        });

      piperRuntime = pkgs.python3.withPackages (_: [ piperModule ]);

      amyModel = pkgs.fetchurl {
        name = "en_US-amy-low.onnx";
        url = "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/low/en_US-amy-low.onnx";
        hash = "sha256-pakau33g8QQ1iiWt7UgN2s8f8HYohjJYhuxAai6GqrM=";
      };

      amyModelConfig = pkgs.fetchurl {
        name = "en_US-amy-low.onnx.json";
        url = "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/low/en_US-amy-low.onnx.json";
        hash = "sha256-IlCppgW43DWhFnF/rcUFZpXdgJ40oV0C9yoPUtU9Prs=";
      };

      amyLowVoice = pkgs.runCommand "firefox-tts-en_US-amy-low" { } ''
        mkdir -p "$out"
        ln -s ${amyModel} "$out/en_US-amy-low.onnx"
        ln -s ${amyModelConfig} "$out/en_US-amy-low.onnx.json"
        cat > "$out/VOICE-ATTRIBUTION.md" <<'EOF'
        Voice: Amy, US English, low quality (16 kHz)

        Source: https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/amy/low
        Model card: https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/amy/low/MODEL_CARD
        Upstream voice license: CC BY-SA 4.0, as referenced by the model card:
        https://github.com/MycroftAI/mimic3-voices/blob/master/LICENSE

        The ONNX model and JSON metadata are included without modification.
        EOF
      '';

      firefoxTtsExtension = pkgs.stdenvNoCC.mkDerivation {
        pname = "firefox-tts";
        version = "0.1.2";
        src = self;
        nativeBuildInputs = [ pkgs.python3 ];
        dontConfigure = true;
        dontBuild = true;

        installPhase = ''
          runHook preInstall
          addon_dir="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
          mkdir -p "$addon_dir"
          python tools/build_xpi.py --output "$TMPDIR/firefox-tts-0.1.2.xpi"
          install -m 0444 "$TMPDIR/firefox-tts-0.1.2.xpi" "$addon_dir/firefox-tts@sguzman.dev.xpi"
          runHook postInstall
        '';

        passthru.addonId = "firefox-tts@sguzman.dev";
        meta = {
          description = "Firefox Developer Edition read-aloud extension";
          platforms = [ "x86_64-linux" ];
        };
      };

      nativeHost = pkgs.writeShellScriptBin "firefox-tts-piper-native-host" ''
        export CUDA_VISIBLE_DEVICES=""
        export EDGE_TTS_PIPER_VOICE_DIR="${amyLowVoice}"
        export PATH="${pkgs.ffmpeg}/bin:$PATH"
        exec "${piperRuntime}/bin/python" "${self}/native/linux-piper/linux_piper_host.py" "$@"
      '';

      nativeMessagingManifest = pkgs.writeText
        "com.sguzman.firefox_tts.linux_piper.json"
        (builtins.toJSON {
          name = "com.sguzman.firefox_tts.linux_piper";
          description = "Firefox TTS CPU-only Piper native messaging host";
          path = "${nativeHost}/bin/firefox-tts-piper-native-host";
          type = "stdio";
          allowed_extensions = [ "firefox-tts@sguzman.dev" ];
        });
    in {
      packages.${system} = {
        default = firefoxTtsExtension;
        firefox-tts = firefoxTtsExtension;
        native-host = nativeHost;
        native-messaging-manifest = nativeMessagingManifest;
        amy-low-voice = amyLowVoice;
      };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          pkgs.firefox-devedition
          pkgs.geckodriver
          pkgs.git
          pkgs.nodejs
          pkgs.python3
          pkgs.ffmpeg
          pkgs.unzip
          piperRuntime
          nativeHost
        ];

        shellHook = ''
          export EDGE_TTS_PIPER_VOICE_DIR="${amyLowVoice}"
          echo "Firefox TTS QA shell: Firefox Developer Edition, CPU-only Piper, and en_US-amy-low are available."
        '';
      };

      homeManagerModules.default = import ./nix/home-manager-module.nix { inherit self; };
    };
}
