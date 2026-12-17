# Mobile data on Verizon

## The problem

Calls, SMS and VoLTE work, but mobile data doesn't, and Settings shows no APN menu.

MediaTek's modem keeps its own copy of the data settings. Stock firmware's framework sends them;
AOSP doesn't. Verizon's modem profile then allows IMS but refuses the internet APN
(`VZWINTERNET`, `+CME ERROR: 5752`). The APN menu is separate: Verizon's carrier config hides it.

## The workaround

[`jellystar-data.sh`](jellystar-data.sh) is a Magisk boot script that sends the settings to the
modem after each boot and shows the APN menu again. It needs root, lives in `/data` (so updates
keep it) and assumes the SIM is in slot 1.

Tested on 20261212 on Verizon's network.

### Install

You need an unlocked bootloader (already the case with LineageOS), USB debugging, `adb` and
`fastboot`.

1. From the release **matching the installed build** (*Settings > About phone*), download
   `boot.img`, `boot-magisk-v*.img` and `SHA256SUMS`, then check them:
   ```sh
   sha256sum -c SHA256SUMS --ignore-missing
   ```
2. Flash Magisk's boot image:
   ```sh
   adb reboot bootloader
   fastboot flash boot boot-magisk-v*.img
   fastboot reboot
   ```
3. Install the Magisk app of the **same version** from
   [Magisk's releases](https://github.com/topjohnwu/Magisk/releases), open it and accept
   *Requires Additional Setup* if asked. The phone reboots.
4. In Magisk's *Superuser* tab, switch **Shell** on.
5. From the root of this repository, copy the script to the phone and reboot:
   ```sh
   adb push docs/jellystar-data.sh /data/local/tmp/
   adb shell su -c "'cp /data/local/tmp/jellystar-data.sh /data/adb/service.d/ && chmod 755 /data/adb/service.d/jellystar-data.sh'"
   adb shell rm /data/local/tmp/jellystar-data.sh
   adb reboot
   ```
6. Optionally switch **Shell** off again. The boot script doesn't need it.

### Check that it works

Unlock the phone, wait about three minutes, turn Wi-Fi off and open a web page. The script's
log should show three sends and then `APN menu settings applied`:

```sh
adb logcat -d -s jellydata
```

The APN menu is under *Settings > Network & internet > SIMs > Access Point Names*.

## After every update

Updates replace the boot image, which removes root, and the script stops running.

1. Let the Updater download and **finish installing**. Don't reboot yet.
2. Open Magisk > *Install* > **Install to inactive slot (After OTA)**.
3. Reboot from Magisk.
4. Turn Wi-Fi off and check that a page loads.

Don't use *Install to inactive slot* before the Updater has finished: the phone bootloops.

If you rebooted without step 2, flash that release's `boot-magisk-v*.img` as in *Install*,
steps 1 and 2. Apps, data and the script stay.

Don't use `adb remount` on this phone: the overlay it creates makes the Updater fail.

## Removing it

```sh
adb shell su -c "'rm /data/adb/service.d/jellystar-data.sh'"
```

(Switch **Shell** on in Magisk first.) To un-root as well, flash the matching release's
`boot.img`:

```sh
adb reboot bootloader
fastboot flash boot boot.img
fastboot reboot
```

**Never relock the bootloader** with LineageOS installed: the phone won't boot.

## The permanent fix

[`datasync/`](../datasync) is a small system app that does the same from inside the ROM, without
root, and `rro_overlays/CarrierConfigJellystar` now shows the APN menu. **Neither has been built
or tested in a ROM image.** The same RIL call was tested by hand. Once a release includes both,
remove the script and un-root.
