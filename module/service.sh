#!/system/bin/sh
# Robinhood Control: restore settings after boot, then watch charger and battery.
MODDIR=${0%/*}
export MODDIR

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
sleep 20

# Never run two watchers
PIDF=/data/adb/robinhood/guard.pid
mkdir -p /data/adb/robinhood
if [ -f "$PIDF" ] && kill -0 "$(cat $PIDF)" 2>/dev/null; then exit 0; fi
echo $$ > "$PIDF"

while true; do
	sh "$MODDIR/rh.sh" guard >/dev/null 2>&1
	# Check often only while a charger is connected
	if grep -q 1 /sys/class/power_supply/usb/online /sys/class/power_supply/ac/online 2>/dev/null; then
		sleep 10
	else
		sleep 30
	fi
done
