#!/system/bin/sh
# Magisk boot script (/data/adb/service.d). Tells the Jelly Star's modem that mobile data is on,
# without which Verizon refuses the internet APN. Temporary, until the ROM includes datasync/.
# Assumes the SIM is in slot 1. Logs: adb logcat -d -s jellydata
HAL=vendor.mediatek.hardware.mtkradioex.data.IMtkRadioExData/slot1

until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
until getprop gsm.sim.state | grep -q '^LOADED'; do sleep 5; done

n=0
# Sent a few times: the RIL may not be ready for the first one.
for wait in 10 30 60; do
    sleep $wait
    n=$((n + 1))
    ROAM=0
    dumpsys isub | grep -q 'id=1 .*dataRoaming=1' && ROAM=1
    # serial, array of 5 (data, roaming, default slot, -2 = unchanged x2), client id 4
    service call $HAL 8 i32 $n i32 5 i32 1 i32 $ROAM i32 0 i32 -2 i32 -2 i32 4 >/dev/null
    log -t jellydata "sent data settings ($n), roaming $ROAM"
    # Retry now instead of waiting out Android's back-off, unless data is already up or off.
    sleep 5
    if [ "$(settings get global mobile_data)" = 1 ] &&
            [ "$(ip -o -4 addr show | grep -c ccmni)" = 0 ]; then
        svc data disable
        sleep 3
        svc data enable
    fi
done

# Show the APN menu, which Verizon's carrier config hides. Updates reset this.
cmd phone cc set-value -p -s 0 apn_expand_bool true >/dev/null
cmd phone cc set-value -p -s 0 allow_adding_apns_bool true >/dev/null
log -t jellydata "APN menu settings applied"
