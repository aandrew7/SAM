# Pushbullet Bridge (SAM)

These helpers let you treat S.A.M. as a Pushbullet device for outbound pushes while keeping the rest of your Pushbullet usage untouched. Nothing is forwarded automatically unless you explicitly run `pushbullet-send.sh`, so you stay in control.

## Setup

1. Put your API key somewhere private (do **not** check it into Git). Either set it at runtime:
   ```bash
   export PUSHBULLET_API_KEY="__PASTE_YOUR_PUSHBULLET_KEY_HERE__"
   ```
   or write it to `~/.pushbullet-api-key` (the file is only read by these scripts, not tracked by git).
2. Optionally pick a default device nickname so `pushbullet-send.sh` targets it without extra flags:
   ```bash
   export PUSHBULLET_DEFAULT_DEVICE="SAM"
   ```
   When you first run `scripts/pushbullet-list-devices.sh`, note the exact nickname of the Pushbullet device you want S.A.M. to represent (`SAM`, `Phone`, etc.).
3. Make sure the `scripts/` helpers are executable (already done with `chmod +x scripts/pushbullet-*.sh`).

## Ensuring SAM is a device

```bash
./scripts/pushbullet-register-device.sh
```

If you don't already have a Pushbullet device named `SAM`, this registers one via the API. After you run it, the device onboarding will show `SAM` under **Devices** so the helper scripts can reliably target it instead of showing up in **People**. You only need to run this once unless you delete the device later.

## Listing devices

```bash
./scripts/pushbullet-list-devices.sh
```

It prints every active device (nickname, iden, model, type). Pick the nickname you want this assistant to send pushes from; use it as `--device NAME` or via `PUSHBULLET_DEFAULT_DEVICE`.

## Sending a push

```bash
./scripts/pushbullet-send.sh --device SAM --title "Gateway" --body "All systems nominal."
```

If you prefer to pipe or read from a file:

```bash
./scripts/pushbullet-send.sh --device "My Phone" --title "Logs" < storage/status.log
./scripts/pushbullet-send.sh --device SAM --body-file notes/today.txt
```

If you have a go-to device (like `Chrome` or `IRONLION`), set it once:

```bash
./scripts/pushbullet-set-default-device.sh IRONLION
```

The helper stores that nickname in `~/.pushbullet-default-device`, and `pushbullet-send.sh` will automatically target it on future runs unless you pass `--device`. You can also override it temporarily in a command if you need to hit another device.

You can invoke the helper from this chat by asking S.A.M. to run it for you. For example:

> *“S.A.M., push this note to SAM: gateway watched”*

Then I’ll call `scripts/pushbullet-send.sh --device SAM --body "gateway watched"`. Nothing else on Pushbullet is touched unless you call the script explicitly.

## Special behaviour

- The scripts will not poll Pushbullet or inject incoming pushes into the chat unless you ask for a two-way bridge. Right now, we keep the connection outbound-only for the `SAM` device and leave your other devices untouched.
- To send to a different device, just add `--device "Other Name"` to the command. The helper looks up the device by nickname (case-insensitive) and uses its `iden`.
- If you prefer to hard-code the device ID, use `--device-id` instead of `--device`.

If you want me to run a push automatically when a certain event occurs (gateway restart, node alert, etc.), I can wire that up to call `scripts/pushbullet-send.sh` for you-just describe the trigger and recipient. Let me know when you're ready for that level of automation.