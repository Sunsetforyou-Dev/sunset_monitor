const monitor = document.getElementById('admin-overlay');
const targetName = document.getElementById('target-name');
const targetId = document.getElementById('target-id');
const keyElements = new Map();
const codeToKey = new Map();
const mouseToKey = new Map();
const capturedKeys = new Map();

const uiKeyIds = {
    ESC: 'k-ESC',
    F1: 'k-F1',
    F2: 'k-F2',
    F3: 'k-F3',
    F4: 'k-F4',
    F5: 'k-F5',
    F6: 'k-F6',
    F7: 'k-F7',
    F8: 'k-F8',
    F9: 'k-F9',
    F10: 'k-F10',
    F11: 'k-F11',
    F12: 'k-F12',
    GRAVE: 'k-TILDE',
    1: 'k-1',
    2: 'k-2',
    3: 'k-3',
    4: 'k-4',
    5: 'k-5',
    6: 'k-6',
    7: 'k-7',
    8: 'k-8',
    9: 'k-9',
    0: 'k-0',
    MINUS: 'k-MINUS',
    EQUALS: 'k-EQ',
    BACKSPACE: 'k-BKSP',
    TAB: 'k-TAB',
    Q: 'k-Q',
    W: 'k-W',
    E: 'k-E',
    R: 'k-R',
    T: 'k-T',
    Y: 'k-Y',
    U: 'k-U',
    I: 'k-I',
    O: 'k-O',
    P: 'k-P',
    LBRACKET: 'k-LBKT',
    RBRACKET: 'k-RBKT',
    BACKSLASH: 'k-BSLASH',
    CAPS: 'k-CAPS',
    A: 'k-A',
    S: 'k-S',
    D: 'k-D',
    F: 'k-F',
    G: 'k-G',
    H: 'k-H',
    J: 'k-J',
    K: 'k-K',
    L: 'k-L',
    SEMICOLON: 'k-SEMI',
    APOSTROPHE: 'k-QUOT',
    ENTER: 'k-ENT',
    SHIFT_LEFT: 'k-LSFT',
    Z: 'k-Z',
    X: 'k-X',
    C: 'k-C',
    V: 'k-V',
    B: 'k-B',
    N: 'k-N',
    M: 'k-M',
    COMMA: 'k-COMMA',
    PERIOD: 'k-DOT',
    SLASH: 'k-SLASH',
    SHIFT_RIGHT: 'k-RSFT',
    CTRL_LEFT: 'k-LCTRL',
    ALT_LEFT: 'k-LALT',
    SPACE: 'k-SPC',
    ALT_RIGHT: 'k-RALT',
    CTRL_RIGHT: 'k-RCTRL',
    INSERT: 'k-INS',
    HOME: 'k-HOM',
    DELETE: 'k-DEL',
    END: 'k-END',
    PAGE_UP: 'k-PGU',
    PAGE_DOWN: 'k-PGD',
    ARROW_LEFT: 'k-LEFT',
    ARROW_UP: 'k-UP',
    ARROW_DOWN: 'k-DOWN',
    ARROW_RIGHT: 'k-RIGHT',
    LEFT_CLICK: 'mouse-lmb',
    MIDDLE_CLICK: 'mouse-mmb',
    RIGHT_CLICK: 'mouse-rmb',
};

let captureEnabled = false;
let captureSession = 0;

Object.entries(uiKeyIds).forEach(([keyId, elementId]) => {
    const element = document.getElementById(elementId);
    if (element) {
        keyElements.set(keyId, element);
    }
});

function setVisible(visible) {
    monitor.classList.toggle('hidden', !visible);
    monitor.setAttribute('aria-hidden', visible ? 'false' : 'true');
}

function setTarget(target) {
    if (!target) {
        return;
    }

    targetName.textContent = target.name || 'Unknown';
    targetId.textContent = target.id ? `#${target.id}` : '#0';
}

function resetKeys() {
    keyElements.forEach((element) => {
        element.classList.remove('on');
    });
}

function updateKeys(keys) {
    if (!keys || typeof keys !== 'object') {
        return;
    }

    Object.entries(keys).forEach(([key, pressed]) => {
        const element = keyElements.get(key);
        if (element) {
            element.classList.toggle('on', pressed === true);
        }
    });
}

function nuiPost(name, payload) {
    const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'sunset_monitor';

    fetch(`https://${resource}/${name}`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify(payload || {}),
    }).catch(() => {});
}

function rebuildCaptureMaps(keyMap) {
    codeToKey.clear();
    mouseToKey.clear();

    const keys = keyMap && Array.isArray(keyMap.keys) ? keyMap.keys : [];
    const mouse = keyMap && Array.isArray(keyMap.mouse) ? keyMap.mouse : [];

    keys.forEach((key) => {
        if (key && typeof key.id === 'string' && typeof key.code === 'string') {
            codeToKey.set(key.code, key.id);
        }
    });

    mouse.forEach((button) => {
        if (button && typeof button.id === 'string' && typeof button.button === 'number') {
            mouseToKey.set(button.button, button.id);
        }
    });
}

function stopCapture(session) {
    releaseCapturedKeys('nui-stop');
    captureEnabled = false;
    captureSession = Number.isFinite(session) ? session : 0;
    capturedKeys.clear();
    codeToKey.clear();
    mouseToKey.clear();
}

function setCaptureEnabled(enabled, keyMap, session) {
    if (enabled !== true) {
        stopCapture(session);
        return;
    }

    captureEnabled = true;
    captureSession = Number.isFinite(session) ? session : 0;
    capturedKeys.clear();
    rebuildCaptureMaps(keyMap);
}

function sendCapturedKey(keyId, pressed, source) {
    if (!captureEnabled || captureSession <= 0 || !keyId) {
        return;
    }

    if (capturedKeys.get(keyId) === pressed) {
        return;
    }

    capturedKeys.set(keyId, pressed);
    nuiPost('inputDelta', {
        session: captureSession,
        source,
        keys: {
            [keyId]: pressed,
        },
    });
}

function releaseCapturedKeys(source) {
    if (!captureEnabled || captureSession <= 0 || capturedKeys.size <= 0) {
        capturedKeys.clear();
        return;
    }

    const releasedKeys = {};

    capturedKeys.forEach((pressed, keyId) => {
        if (pressed === true) {
            releasedKeys[keyId] = false;
        }
    });

    capturedKeys.clear();

    if (Object.keys(releasedKeys).length <= 0) {
        return;
    }

    nuiPost('inputDelta', {
        session: captureSession,
        source,
        keys: releasedKeys,
    });
}

window.addEventListener('keydown', (event) => {
    if (!captureEnabled || event.repeat) {
        return;
    }

    sendCapturedKey(codeToKey.get(event.code), true, 'nui-keyboard');
});

window.addEventListener('keyup', (event) => {
    if (!captureEnabled) {
        return;
    }

    sendCapturedKey(codeToKey.get(event.code), false, 'nui-keyboard');
});

window.addEventListener('mousedown', (event) => {
    if (!captureEnabled) {
        return;
    }

    sendCapturedKey(mouseToKey.get(event.button), true, 'nui-mouse');
});

window.addEventListener('mouseup', (event) => {
    if (!captureEnabled) {
        return;
    }

    sendCapturedKey(mouseToKey.get(event.button), false, 'nui-mouse');
});

window.addEventListener('contextmenu', (event) => {
    if (captureEnabled) {
        event.preventDefault();
    }
});

window.addEventListener('blur', () => {
    releaseCapturedKeys('nui-blur');
});

document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
        releaseCapturedKeys('nui-hidden');
    }
});

window.addEventListener('message', (event) => {
    const data = event.data || {};

    if (data.target) {
        setTarget(data.target);
    }

    switch (data.action) {
        case 'show':
            resetKeys();
            setVisible(true);
            break;
        case 'hide':
            setVisible(false);
            resetKeys();
            break;
        case 'reset':
            resetKeys();
            break;
        case 'updateKeys':
            updateKeys(data.keys);
            break;
        case 'capture:set':
            setCaptureEnabled(data.enabled, data.keyMap, data.session);
            break;
        default:
            break;
    }
});

setVisible(false);
