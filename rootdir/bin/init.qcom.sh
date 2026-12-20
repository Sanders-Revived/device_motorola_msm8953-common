#!/vendor/bin/sh

# Copyright (c) 2009-2016, The Linux Foundation. All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#     * Redistributions of source code must retain the above copyright
#       notice, this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of The Linux Foundation nor
#       the names of its contributors may be used to endorse or promote
#       products derived from this software without specific prior written
#       permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NON-INFRINGEMENT ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT OWNER OR
# CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
# EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
# PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
# OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
# WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR
# OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF
# ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#

echo 1 > /proc/sys/net/ipv6/conf/default/accept_ra_defrtr

# Stage MCFG profiles from FSG when modem_pr is unavailable.
modem_config_dir=/data/vendor/modem_config
mcfg_sw_dir=$modem_config_dir/mcfg_sw
modem_info=/vendor/firmware_mnt/verinfo/ver_info.txt

if [ ! -f "$modem_info" ] && [ -f /vendor/firmware_mnt/image/Ver_Info.txt ]; then
    modem_info=/vendor/firmware_mnt/image/Ver_Info.txt
fi

if [ -f "$modem_config_dir/ver_info.txt" ]; then
    prev_version_info=`cat "$modem_config_dir/ver_info.txt"`
else
    prev_version_info=""
fi

if [ -f "$modem_info" ]; then
    cur_version_info=`cat "$modem_info"`
else
    cur_version_info=""
fi

config_source=""
config_target="$modem_config_dir"
fsg_product=`getprop ro.product.device`

if [ -z "$fsg_product" ]; then
    fsg_product=`getprop ro.boot.product.device`
fi

if [ -d /vendor/firmware_mnt/image/modem_pr/mcfg/configs/mcfg_sw ]; then
    config_source=/vendor/firmware_mnt/image/modem_pr/mcfg/configs
elif [ -n "$fsg_product" ] && [ -d "/vendor/fsg/$fsg_product" ]; then
    config_source="/vendor/fsg/$fsg_product"
    config_target=$mcfg_sw_dir
fi

source_has_mbn=false
if [ -n "$config_source" ] && [ -n "`find "$config_source" -name '*.mbn' -print 2>/dev/null | head -n 1`" ]; then
    source_has_mbn=true
fi

installed_has_mbn=false
if [ -n "`find "$mcfg_sw_dir" -name '*.mbn' -print 2>/dev/null | head -n 1`" ]; then
    installed_has_mbn=true
fi

if [ "$source_has_mbn" = "true" ] && \
        { [ "$installed_has_mbn" != "true" ] || [ "$prev_version_info" != "$cur_version_info" ]; }; then
    # Do not erase a working configuration unless a usable source was found.
    chmod g+w -R "$modem_config_dir"/* 2>/dev/null
    rm -rf "$modem_config_dir"/*
    mkdir -p "$config_target"

    cp -rL "$config_source"/. "$config_target"/

    if [ -f /vendor/firmware_mnt/image/modem_pr/mbn_ota.txt ]; then
        cp /vendor/firmware_mnt/image/modem_pr/mbn_ota.txt "$modem_config_dir/"
    fi

    if [ -n "$cur_version_info" ]; then
        printf '%s\n' "$cur_version_info" > "$modem_config_dir/ver_info.txt"
    fi

    # QCRIL runs as radio and needs to be able to read the staged tree.
    chown -R radio.root "$modem_config_dir"/*
fi

if [ -n "`find "$mcfg_sw_dir" -name '*.mbn' -print 2>/dev/null | head -n 1`" ]; then
    chmod g-w "$modem_config_dir"
    setprop ro.vendor.ril.mbn_copy_completed 1
fi

# check build variant for printk logging
# current default minimum boot-time-default
buildvariant=`getprop ro.build.type`
case "$buildvariant" in
    "userdebug" | "eng")
        # set default loglevel to KERN_INFO
        echo "6 6 1 7" > /proc/sys/kernel/printk
        ;;
    *)
        # set default loglevel to KERN_WARNING
        echo "4 4 1 4" > /proc/sys/kernel/printk
        ;;
esac
