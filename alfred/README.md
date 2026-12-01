# Alfred workflows

## Markdown a LinkedIn

Copy Markdown, run `mdli` in Alfred, and paste the resulting Unicode-formatted
text into LinkedIn. The conversion runs locally and does not publish anything.
The repository includes the same Apple Silicon binary as the installed 1.0.1
export, plus its Swift source. On other Macs the launcher uses `/usr/bin/swift`
and requires Xcode Command Line Tools.

## Portapapeles a Markdown

Copy formatted content, open Alfred, type `clipmd`, then paste the result with
⌘V. The workflow runs the same HTML converter as
[Clipboard2Markdown](https://euangoddard.github.io/clipboard2markdown/), without
opening the website or using Pandoc. It leaves the clipboard unchanged if the
source application did not supply HTML. Browsers may normalize copied HTML
before a web paste; parity is for the same HTML input.

The workflow runs locally in macOS WebKit, without contacting the website. The dotfiles
includes the same Apple Silicon binary as the installed 2.0.0 export. On other
Macs the launcher uses `/usr/bin/swift` and requires Xcode Command Line Tools.
The workflow installer below detects Alfred 6 first, then Alfred 5, and does
not replace an existing import with the same bundle ID.

The two MIT-licensed upstream scripts and their license in
`clipboard-markdown/upstream/` are verbatim copies of Clipboard2Markdown
revision `4dc4ff2632157c7a0b4acd743d5efddac3219ef1`. The Swift adapter loads only
the converter, not the web paste UI.

## Restart Bluetooth

Use this when a paired keyboard or another Bluetooth device is unavailable or
its Connect action is greyed out.

1. Open Alfred.
2. Type `bt restart`.
3. Press Return.

Bluetooth turns off for two seconds and then turns on again. Connected
Bluetooth devices will briefly disconnect and should reconnect automatically.
Keep the Mac's built-in keyboard/trackpad or a wired input device available in
case a device needs to be paired again.

The workflow includes its restart script and shows an Alfred notification when
the power cycle is complete. The same command can be run through the repository
wrapper from a terminal:

```sh
~/dotfiles/bin/restart-bluetooth
```

### Installation

The script requires `blueutil`, declared in the repository `Brewfile`. Running
`install.sh` installs it through `brew bundle` and links the workflow into
Alfred 6 (or Alfred 5 if Alfred 6 is absent). For a standalone installation of the dependency, run:

```sh
brew install blueutil
```

The installer leaves an existing workflow at the same destination untouched.
To install only the Alfred workflows without running the full setup, run:

```sh
bash ~/dotfiles/scripts/mac/install-alfred-workflows.sh
```

To import or update the workflow manually, zip the contents of
`alfred/restart-bluetooth` as an `.alfredworkflow` file and open it with Alfred.
Because the restart script is bundled, the exported workflow does not depend on
the location of this repository.

### If the device still does not connect

Open System Settings > Bluetooth, turn the keyboard off and on, and try Connect
again. If it remains unavailable, remove and pair the keyboard again. Updating
the keyboard firmware is a separate maintenance step and is not performed by
this workflow.
