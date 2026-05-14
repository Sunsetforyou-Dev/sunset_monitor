const monitor = document.getElementById('monitor');
const targetName = document.getElementById('targetName');
const targetId = document.getElementById('targetId');
const keyElements = new Map();
const codeToKey = new Map();
const mouseToKey = new Map();
const capturedKeys = new Map();

let captureEnabled = false;
let captureSession = 0;

document.querySelectorAll('[data-key]').forEach((element) => {
    keyElements.set(element.dataset.key, element);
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
    targetId.textContent = target.id ? `ID ${target.id}` : 'ID -';
}

function resetKeys() {
    keyElements.forEach((element) => {
        element.classList.remove('pressed');
    });
}

function updateKeys(keys) {
    if (!keys || typeof keys !== 'object') {
        return;
    }

    Object.entries(keys).forEach(([key, pressed]) => {
        const element = keyElements.get(key);
        if (element) {
            element.classList.toggle('pressed', pressed === true);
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

function clearCapturedKeys() {
    capturedKeys.clear();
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
    clearCapturedKeys();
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
