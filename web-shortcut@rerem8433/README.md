# Create a website shortcut

Create a shortcut to a website directly from Nemo, in any folder or on the desktop.

## Usage

1. Right-click an **empty area** in a folder or on the desktop.
2. Choose **Create a website shortcut**.
3. Enter the website address (`https://` is added automatically if missing).
4. Enter the shortcut name.

A launcher (`.desktop` file) is created in the current folder. Double-click it to open the website in your **default browser**.

## Details

- The action only appears when nothing is selected (right-click on an empty area).
- If a shortcut with the same name already exists, you are asked before it is replaced.
- The shortcut is marked as trusted, so Nemo opens it without the "untrusted launcher" prompt.
- Only `http://` and `https://` addresses are accepted.
- Works in local and network folders, as long as the folder is writable.

## Dependencies

`zenity`, `xdg-utils` and `gettext-base`, all installed by default on Linux Mint.

## Translations

English, French, Spanish and Russian. New translations are welcome.
