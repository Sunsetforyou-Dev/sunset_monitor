Config = {}

Config.Debug = true
Config.InputDiagnostics = true

-- Add the identifiers that are allowed to use /spec here.
-- Examples:
-- 'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx'
-- 'steam:110000100000000'
-- 'discord:123456789012345678'
Config.AdminIdentifiers = {
    'discord:816640087366434836',
}

Config.NotifyPrefix = '^3[Spectate]^7 '

-- Browser input is captured by the hidden target NUI and forwarded to Lua
-- using these physical KeyboardEvent.code values.
Config.BrowserKeys = {
    { id = 'ESC',         label = 'Esc',       code = 'Escape' },
    { id = 'F1',          label = 'F1',        code = 'F1' },
    { id = 'F2',          label = 'F2',        code = 'F2' },
    { id = 'F3',          label = 'F3',        code = 'F3' },
    { id = 'F4',          label = 'F4',        code = 'F4' },
    { id = 'F5',          label = 'F5',        code = 'F5' },
    { id = 'F6',          label = 'F6',        code = 'F6' },
    { id = 'F7',          label = 'F7',        code = 'F7' },
    { id = 'F8',          label = 'F8',        code = 'F8' },
    { id = 'F9',          label = 'F9',        code = 'F9' },
    { id = 'F10',         label = 'F10',       code = 'F10' },
    { id = 'F11',         label = 'F11',       code = 'F11' },
    { id = 'F12',         label = 'F12',       code = 'F12' },

    { id = 'GRAVE',       label = '`',         code = 'Backquote' },
    { id = '1',           label = '1',         code = 'Digit1' },
    { id = '2',           label = '2',         code = 'Digit2' },
    { id = '3',           label = '3',         code = 'Digit3' },
    { id = '4',           label = '4',         code = 'Digit4' },
    { id = '5',           label = '5',         code = 'Digit5' },
    { id = '6',           label = '6',         code = 'Digit6' },
    { id = '7',           label = '7',         code = 'Digit7' },
    { id = '8',           label = '8',         code = 'Digit8' },
    { id = '9',           label = '9',         code = 'Digit9' },
    { id = '0',           label = '0',         code = 'Digit0' },
    { id = 'MINUS',       label = '-',         code = 'Minus' },
    { id = 'EQUALS',      label = '=',         code = 'Equal' },
    { id = 'BACKSPACE',   label = 'Backspace', code = 'Backspace' },

    { id = 'TAB',         label = 'Tab',       code = 'Tab' },
    { id = 'Q',           label = 'Q',         code = 'KeyQ' },
    { id = 'W',           label = 'W',         code = 'KeyW' },
    { id = 'E',           label = 'E',         code = 'KeyE' },
    { id = 'R',           label = 'R',         code = 'KeyR' },
    { id = 'T',           label = 'T',         code = 'KeyT' },
    { id = 'Y',           label = 'Y',         code = 'KeyY' },
    { id = 'U',           label = 'U',         code = 'KeyU' },
    { id = 'I',           label = 'I',         code = 'KeyI' },
    { id = 'O',           label = 'O',         code = 'KeyO' },
    { id = 'P',           label = 'P',         code = 'KeyP' },
    { id = 'LBRACKET',    label = '[',         code = 'BracketLeft' },
    { id = 'RBRACKET',    label = ']',         code = 'BracketRight' },
    { id = 'BACKSLASH',   label = '\\',        code = 'Backslash' },

    { id = 'CAPS',        label = 'Caps',      code = 'CapsLock' },
    { id = 'A',           label = 'A',         code = 'KeyA' },
    { id = 'S',           label = 'S',         code = 'KeyS' },
    { id = 'D',           label = 'D',         code = 'KeyD' },
    { id = 'F',           label = 'F',         code = 'KeyF' },
    { id = 'G',           label = 'G',         code = 'KeyG' },
    { id = 'H',           label = 'H',         code = 'KeyH' },
    { id = 'J',           label = 'J',         code = 'KeyJ' },
    { id = 'K',           label = 'K',         code = 'KeyK' },
    { id = 'L',           label = 'L',         code = 'KeyL' },
    { id = 'SEMICOLON',   label = ';',         code = 'Semicolon' },
    { id = 'APOSTROPHE',  label = "'",         code = 'Quote' },
    { id = 'ENTER',       label = 'Enter',     code = 'Enter' },

    { id = 'SHIFT_LEFT',  label = 'Shift',     code = 'ShiftLeft' },
    { id = 'Z',           label = 'Z',         code = 'KeyZ' },
    { id = 'X',           label = 'X',         code = 'KeyX' },
    { id = 'C',           label = 'C',         code = 'KeyC' },
    { id = 'V',           label = 'V',         code = 'KeyV' },
    { id = 'B',           label = 'B',         code = 'KeyB' },
    { id = 'N',           label = 'N',         code = 'KeyN' },
    { id = 'M',           label = 'M',         code = 'KeyM' },
    { id = 'COMMA',       label = ',',         code = 'Comma' },
    { id = 'PERIOD',      label = '.',         code = 'Period' },
    { id = 'SLASH',       label = '/',         code = 'Slash' },
    { id = 'SHIFT_RIGHT', label = 'Shift',     code = 'ShiftRight' },

    { id = 'CTRL_LEFT',   label = 'Ctrl',      code = 'ControlLeft' },
    { id = 'ALT_LEFT',    label = 'Alt',       code = 'AltLeft' },
    { id = 'SPACE',       label = 'Space',     code = 'Space' },
    { id = 'ALT_RIGHT',   label = 'Alt',       code = 'AltRight' },
    { id = 'CTRL_RIGHT',  label = 'Ctrl',      code = 'ControlRight' },
    { id = 'INSERT',      label = 'Ins',       code = 'Insert' },
    { id = 'HOME',        label = 'Home',      code = 'Home' },
    { id = 'DELETE',      label = 'Del',       code = 'Delete' },
    { id = 'END',         label = 'End',       code = 'End' },
    { id = 'PAGE_UP',     label = 'Pg Up',     code = 'PageUp' },
    { id = 'PAGE_DOWN',   label = 'Pg Dn',     code = 'PageDown' },
    { id = 'ARROW_LEFT',  label = 'Left',      code = 'ArrowLeft' },
    { id = 'ARROW_UP',    label = 'Up',        code = 'ArrowUp' },
    { id = 'ARROW_DOWN',  label = 'Down',      code = 'ArrowDown' },
    { id = 'ARROW_RIGHT', label = 'Right',     code = 'ArrowRight' },
}

Config.MouseButtons = {
    { id = 'LEFT_CLICK',  label = 'Left Click',  button = 0 },
    { id = 'RIGHT_CLICK', label = 'Right Click', button = 2 },
}
