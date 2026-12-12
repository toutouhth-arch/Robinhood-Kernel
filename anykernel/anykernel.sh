### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers
## Robinhood Kernel for POCO X7 Pro / Redmi Turbo 4 (rodin) by @dv_Achraf

### AnyKernel setup
# global properties
properties() { '
kernel.string=Robinhood Kernel by @dv_Achraf
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=rodin
device.name2=rodin_global
device.name3=
device.name4=
device.name5=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
## boot shell variables
BLOCK=boot;
IS_SLOT_DEVICE=auto;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# boot install: replace only the kernel Image, keep ramdisk and vendor modules
split_boot;

# Each Robinhood zip is built for one HyperOS version (same kernel as stock).
# Check the kernel that is on the phone now before flashing anything.
WANT=$(cat $AKHOME/rom_sublevel 2>/dev/null);
ROM=$(cat $AKHOME/rom_name 2>/dev/null);
if [ -n "$WANT" ]; then
  HAVE=$( (strings $SPLITIMG/kernel 2>/dev/null || grep -a -o 'Linux version 6\.6\.[0-9]*' $SPLITIMG/kernel 2>/dev/null) | grep -m1 -o 'Linux version 6\.6\.[0-9]*' | sed 's/.*6\.6\.//');
  if [ -z "$HAVE" ]; then
    abort "! Could not read the kernel version of this ROM. Nothing was flashed.";
  fi;
  ui_print " " "ROM kernel: 6.6.$HAVE";
  if [ "$HAVE" != "$WANT" ]; then
    ui_print " " "! This zip is for $ROM (kernel 6.6.$WANT)." "! Your ROM uses kernel 6.6.$HAVE." "! Download the Robinhood zip for your ROM.";
    abort "! Nothing was flashed.";
  fi;
  ui_print "OK: $ROM";
fi;

flash_boot;
## end boot install
