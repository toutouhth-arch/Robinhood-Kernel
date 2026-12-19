#!/system/bin/sh
# Robinhood Control - system profiles for POCO X7 Pro / Redmi Turbo 4 (rodin)
#
# Profiles (off | battery | balanced | gaming) change only a few safe kernel
# settings at run time: swappiness, vfs_cache_pressure, dirty writeback and the
# TCP congestion control. "Off" gives every value back. Nothing is flashed.
# Optional: switch Robinhood Performance together with the profile.
# ZRAM algorithm (lz4 / zstd) is applied once after boot, only on plain zram swap.
#
# Usage: tune.sh status | profile <name> | set <key> <value> | apply | boot

VM=${RT_VM:-/proc/sys/vm}
NET=${RT_NET:-/proc/sys/net/ipv4}
ZRAM=${RT_ZRAM:-/sys/block/zram0}
SWAPS=${RT_SWAPS:-/proc/swaps}
MEMCG=${RT_MEMCG:-/dev/memcg/memory.swappiness /dev/memcg/apps/memory.swappiness}
PERF=${RT_PERF:-/data/adb/modules/robinhood_performance/perf.sh}
PERF_CONF=${RT_PERF_CONF:-/data/adb/robinhood_perf/config}
DIR=${RT_DIR:-/data/adb/robinhood}
CONF=$DIR/tune.conf
ORIG=$DIR/tune.orig          # values before we changed them (reset at every boot)
PERF_PREV=$DIR/tune.perf_prev
PERF_LINKED=$DIR/tune.perf_linked
ZLAST=$DIR/tune.zram_last

mkdir -p "$DIR"
[ -f "$CONF" ] || printf 'profile=off\nswappiness=\ntcp_bbr=1\nzram=stock\nlink_perf=1\n' > "$CONF"

conf_get() { sed -n "s/^$1=//p" "$CONF" | tail -n 1; }
conf_set() {
	grep -v "^$1=" "$CONF" > "$CONF.tmp" 2>/dev/null
	echo "$1=$2" >> "$CONF.tmp"
	mv "$CONF.tmp" "$CONF"
}
num() { case "$1" in ''|*[!0-9]*) echo "";; *) echo "$1";; esac; }
rd() { tr -d '\n' < "$1" 2>/dev/null; }
wr() {
	[ -w "$1" ] || return 1
	[ "$(rd "$1")" = "$2" ] && return 0
	echo "$2" > "$1" 2>/dev/null
}
orig_get() { sed -n "s/^$1=//p" "$ORIG" 2>/dev/null | tail -n 1; }
save_orig() { grep -q "^$1=" "$ORIG" 2>/dev/null || echo "$1=$(rd "$2")" >> "$ORIG"; }

# value given -> set it (remember the old one); empty -> give the old one back
tweak() { # key file value
	[ -e "$2" ] || return 0
	if [ -n "$3" ]; then
		save_orig "$1" "$2"; wr "$2" "$3"
	else
		o=$(orig_get "$1"); [ -n "$o" ] && wr "$2" "$o"
	fi
	return 0
}
swappiness_all() { # value or empty
	tweak swappiness "$VM/swappiness" "$1"
	i=0
	for f in $MEMCG; do
		i=$((i + 1)); tweak "memcg_$i" "$f" "$1"
	done
}

profile_vals() {
	P_SWAP=""; P_VFS=""; P_WB=""; P_PERF=""
	case "$1" in
	battery)  P_SWAP=60; P_VFS=100; P_WB=3000; P_PERF=off ;;
	balanced) P_PERF=auto ;;
	gaming)   P_SWAP=40; P_VFS=50; P_PERF=on ;;
	esac
}

tcp_apply() { # bbr | stock
	f=$NET/tcp_congestion_control
	[ -e "$f" ] || return 0
	if [ "$1" = bbr ]; then
		case " $(rd "$NET/tcp_available_congestion_control") " in *" bbr "*) ;; *) return 0;; esac
		save_orig tcp "$f"; wr "$f" bbr
	else
		o=$(orig_get tcp); [ -n "$o" ] && wr "$f" "$o"
	fi
	return 0
}

perf_mode_now() { sed -n 's/^mode=//p' "$PERF_CONF" 2>/dev/null | tail -n 1; }
perf_installed() { [ -f "$PERF" ]; }
perf_apply() { # off | auto | on
	perf_installed || return 0
	if [ ! -f "$PERF_LINKED" ]; then
		m=$(perf_mode_now); [ -n "$m" ] || m=off
		echo "$m" > "$PERF_PREV"; touch "$PERF_LINKED"
	fi
	sh "$PERF" mode "$1" >/dev/null 2>&1
}
perf_restore() {
	[ -f "$PERF_LINKED" ] || return 0
	m=$(cat "$PERF_PREV" 2>/dev/null); [ -n "$m" ] || m=off
	perf_installed && sh "$PERF" mode "$m" >/dev/null 2>&1
	rm -f "$PERF_LINKED" "$PERF_PREV"
}

restore_all() {
	swappiness_all ""
	tweak vfs "$VM/vfs_cache_pressure" ""
	tweak wb "$VM/dirty_writeback_centisecs" ""
	tcp_apply stock
	perf_restore
	rm -f "$ORIG"
}

apply() {
	p=$(conf_get profile)
	case "$p" in battery|balanced|gaming) ;; *) restore_all; return 0;; esac
	profile_vals "$p"
	sw=$(num "$(conf_get swappiness)")
	[ -n "$sw" ] && [ "$sw" -le 200 ] && P_SWAP=$sw
	swappiness_all "$P_SWAP"
	tweak vfs "$VM/vfs_cache_pressure" "$P_VFS"
	tweak wb "$VM/dirty_writeback_centisecs" "$P_WB"
	if [ "$(conf_get tcp_bbr)" = "1" ]; then tcp_apply bbr; else tcp_apply stock; fi
	if [ "$(conf_get link_perf)" = "1" ]; then perf_apply "$P_PERF"; else perf_restore; fi
}

# ---- ZRAM algorithm (boot only) ----
zram_cur() { sed -n 's/.*\[\([^]]*\)\].*/\1/p' "$ZRAM/comp_algorithm" 2>/dev/null; }
zram_avail() { rd "$ZRAM/comp_algorithm" | tr -d '[]'; }
zram_plain() {
	[ -e "$ZRAM/comp_algorithm" ] || return 1
	bd=$(rd "$ZRAM/backing_dev"); case "$bd" in ""|none) ;; *) return 1;; esac
	grep -q 'zram0' "$SWAPS" 2>/dev/null
}
zram_rebuild() { # algo size dev prio
	echo 1 > "$ZRAM/reset" 2>/dev/null || return 1
	echo "$1" > "$ZRAM/comp_algorithm" 2>/dev/null || return 1
	echo "$2" > "$ZRAM/disksize" 2>/dev/null || return 1
	mkswap "$3" >/dev/null 2>&1 || return 1
	swapon -p "$4" "$3" >/dev/null 2>&1
}
zram_boot() {
	want=$(conf_get zram)
	case "$want" in lz4|zstd) ;; *) return 0;; esac
	zram_plain || { echo "skipped: zram is not plain swap" > "$ZLAST"; return 0; }
	cur=$(zram_cur)
	[ "$cur" = "$want" ] && { echo "already $want" > "$ZLAST"; return 0; }
	case " $(zram_avail) " in *" $want "*) ;; *) echo "skipped: $want not offered by zram" > "$ZLAST"; return 0;; esac
	size=$(rd "$ZRAM/disksize")
	[ -n "$(num "$size")" ] && [ "$size" != 0 ] || { echo "skipped: no disksize" > "$ZLAST"; return 0; }
	dev=""; prio=""; used=0
	while read -r d t s u p; do
		case "$d" in */zram0) dev=$d; used=$u; prio=$p;; esac
	done < "$SWAPS"
	[ -n "$dev" ] || return 0
	[ -n "$(num "$used")" ] || used=0
	# more than ~1 GiB already swapped out: switching would stall the phone
	[ "$used" -le 1048576 ] || { echo "skipped: zram busy" > "$ZLAST"; return 0; }
	if command -v timeout >/dev/null 2>&1; then timeout 90 swapoff "$dev" 2>/dev/null; else swapoff "$dev" 2>/dev/null; fi
	if [ $? -ne 0 ]; then echo "skipped: swapoff failed" > "$ZLAST"; return 0; fi
	if zram_rebuild "$want" "$size" "$dev" "$prio"; then
		echo "now $want" > "$ZLAST"
	else
		# give the phone its old zram back
		zram_rebuild "$cur" "$size" "$dev" "$prio"
		echo "failed: back to $cur" > "$ZLAST"
	fi
}

case "$1" in
status)
	for k in profile swappiness tcp_bbr zram link_perf; do echo "$k=$(conf_get $k)"; done
	echo "cur_swappiness=$(rd "$VM/swappiness")"
	echo "cur_vfs=$(rd "$VM/vfs_cache_pressure")"
	echo "cur_wb=$(rd "$VM/dirty_writeback_centisecs")"
	echo "cur_tcp=$(rd "$NET/tcp_congestion_control")"
	case " $(rd "$NET/tcp_available_congestion_control") " in *" bbr "*) echo "bbr_available=1";; *) echo "bbr_available=0";; esac
	echo "zram_algo=$(zram_cur)"
	echo "zram_avail=$(zram_avail)"
	echo "zram_ok=$(zram_plain && echo 1 || echo 0)"
	echo "zram_last=$(cat "$ZLAST" 2>/dev/null)"
	echo "perf_installed=$(perf_installed && echo 1 || echo 0)"
	echo "perf_mode=$(perf_mode_now)"
	;;
profile)
	case "$2" in off|battery|balanced|gaming) conf_set profile "$2"; apply ;; *) exit 1 ;; esac
	;;
set)
	case "$2" in
	swappiness)
		if [ "$3" = auto ]; then conf_set swappiness ""
		else [ -n "$(num "$3")" ] && [ "$3" -le 200 ] || exit 1; conf_set swappiness "$3"; fi ;;
	tcp_bbr|link_perf) [ "$3" = 1 ] || [ "$3" = 0 ] || exit 1; conf_set "$2" "$3" ;;
	zram) case "$3" in stock|lz4|zstd) conf_set zram "$3" ;; *) exit 1 ;; esac ;;
	*) exit 1 ;;
	esac
	apply
	;;
apply) apply ;;
boot)
	rm -f "$ORIG"
	zram_boot
	apply
	;;
*) echo "usage: $0 status|profile <off|battery|balanced|gaming>|set <key> <value>|apply|boot"; exit 1 ;;
esac
