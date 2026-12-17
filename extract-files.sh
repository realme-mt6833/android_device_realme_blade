#!/bin/bash
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

set -e

DEVICE=blade
VENDOR=realme

MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "${MY_DIR}" ]]; then MY_DIR="${PWD}"; fi

ANDROID_ROOT="${MY_DIR}/../../.."

export TARGET_ENABLE_CHECKELF=true
export PATCHELF_VERSION=0_17_2

HELPER="${ANDROID_ROOT}/tools/extract-utils/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

CLEAN_VENDOR=true
KANG=
SECTION=

while [ "${#}" -gt 0 ]; do
    case "${1}" in
        -n | --no-cleanup )
                CLEAN_VENDOR=false
                ;;
        -k | --kang )
                KANG="--kang"
                ;;
        -s | --section )
                SECTION="${2}"; shift
                CLEAN_VENDOR=false
                ;;
        * )
                SRC="${1}"
                ;;
    esac
    shift
done

if [ -z "${SRC}" ]; then
    SRC="adb"
fi

function blob_fixup() {
    case "${1}" in
        vendor/lib*/hw/audio.primary.mt6833.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libalsautils.so" "libalsautils-v31.so" "${2}"
            grep -q "libstagefright_foundation-v33.so" "${2}" || "${PATCHELF}" --add-needed "libstagefright_foundation-v33.so" "${2}"
            ;;
        vendor/bin/hw/camerahalserver|vendor/lib64/hw/android.hardware.camera.provider@2.6-impl-mediatek.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libutils.so" "libutils-v32.so" "${2}"
            "${PATCHELF}" --replace-needed "libbinder.so" "libbinder-v32.so" "${2}"
            if [[ "${1}" == *"camera.provider@2.6-impl-mediatek.so" ]]; then
                grep -q "libcamera_metadata_shim.so" "${2}" || "${PATCHELF}" --add-needed "libcamera_metadata_shim.so" "${2}"
            fi
            ;;
        vendor/lib64/libmtkcam_stdutils.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libutils.so" "libutils-v32.so" "${2}"
            ;;
        vendor/lib64/libmtkcam_featurepolicy.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --remove-needed "vendor.oplus.hardware.sendextcamcmd-V1-service-impl.so" "${2}"
            "${PATCHELF}" --remove-needed "vendor.oplus.hardware.osense.client-V1-ndk_platform.so" "${2}"
            "${PATCHELF}" --remove-needed "vendor.oplus.hardware.orms@1.0.so" "${2}"
            "${PATCHELF}" --remove-needed "libormshalclient.so" "${2}"
            ;;
        vendor/lib64/lib3a.flash.so|vendor/lib64/libaaa_ltm.so|vendor/lib64/lib3a.sensors.color.so|vendor/lib64/lib3a.sensors.flicker.so|vendor/lib64/lib3a.ae.stat.so)
            [ "$2" = "" ] && return 0
            grep -q "liblog.so" "${2}" || "${PATCHELF}" --add-needed "liblog.so" "${2}"
            ;;
        vendor/lib64/libcam.utils.sensorprovider.so|vendor/lib64/liboplus_mtkcam_lightsensorprovider.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libsensorndkbridge.so" "libsensorndkbridge-v31.so" "${2}"
            ;;
        odm/lib64/libalCFR.so|odm/lib64/libAncHumBokeh.so|odm/lib64/libAncHumBokehPost.so|odm/lib64/libAncHumVideoBase.so|odm/lib64/libcalibverifyW_T.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --remove-rpath "${2}"
            ;;
        vendor/lib*/hw/vendor.mediatek.hardware.pq@2.15-impl.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libutils.so" "libutils-v32.so" "${2}"
            "${PATCHELF}" --replace-needed "libsensorndkbridge.so" "libsensorndkbridge-v31.so" "${2}"
            ;;
        odm/etc/init/vendor.oplus.hardware.biometrics.fingerprint@2.1-service.rc)
            [ "$2" = "" ] && return 0
            sed -i '/^service oplus_fingerprints_sh/,/^$/d' "${2}"
            ;;
        odm/bin/hw/vendor.oplus.hardware.biometrics.fingerprint@2.1-service)
            [ "$2" = "" ] && return 0
            python3 - "${2}" << 'PYEOF'
import struct, sys
path = sys.argv[1]
with open(path, 'rb') as f:
    data = bytearray(f.read())
patches = [
    (0x358fc, 0xf9401e94, 0x140001e5),
    (0x35984, 0xa9067fff, 0x140001c3),
    (0x35b5c, 0xf9401e94, 0x1400014d),
    (0x372fc, 0xf9401e94, 0x14000276),
    (0x37488, 0xb9801ab6, 0x14000213),
    (0x376f0, 0xf9401e94, 0x14000179),
    (0x37afc, 0xf9401e94, 0x14000023),
    (0x30bec, 0xb9801a96, 0x1400035c),
    (0x30fc0, 0xf9401eb4, 0x14000267),
    (0x31048, 0xf9401eb4, 0x14000245),
    (0x31814, 0xf9401eb4, 0x14000023),
]
for off, orig, repl in patches:
    cur = struct.unpack_from('<I', data, off)[0]
    if cur in (orig, repl):
        struct.pack_into('<I', data, off, repl)
with open(path, 'wb') as f:
    f.write(data)
PYEOF
            ;;
        vendor/etc/init/vendor.mediatek.hardware.keymaster_attestation@1.1-service.rc)
            [ "$2" = "" ] && return 0
            sed -i '/interface vendor\.mediatek\.hardware\./d' "${2}"
            ;;
        vendor/bin/mnld)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libsensorndkbridge.so" "libsensorndkbridge-v31.so" "${2}"
            ;;
        vendor/bin/hw/android.hardware.gnss-service.mediatek|vendor/lib64/hw/android.hardware.gnss-impl-mediatek.so|vendor/lib64/hw/android.hardware.gnss@2.1-impl-mediatek.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "android.hardware.gnss-V1-ndk_platform.so" "android.hardware.gnss-V1-ndk.so" "${2}"
            ;;
        vendor/lib64/libmnl.so)
            [ "$2" = "" ] && return 0
            grep -q "libcutils.so" "${2}" || "${PATCHELF}" --add-needed "libcutils.so" "${2}"
            ;;
        vendor/bin/hw/android.hardware.lights-service.mediatek)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "android.hardware.light-V1-ndk_platform.so" "android.hardware.light-V1-ndk.so" "${2}"
            ;;
        vendor/bin/hw/android.hardware.media.c2@1.2-mediatek|vendor/bin/hw/android.hardware.media.c2@1.2-mediatek-64b)
            [ "$2" = "" ] && return 0
            grep -q "libstagefright_foundation-v33.so" "${2}" || "${PATCHELF}" --add-needed "libstagefright_foundation-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libavservices_minijail_vendor.so" "libavservices_minijail.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.0.so" "libcodec2_hidl@1.0-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.1.so" "libcodec2_hidl@1.1-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.2.so" "libcodec2_hidl@1.2-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            ;;
        vendor/lib64/libcodec2_hidl@1.0-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_hidl_plugin.so" "libcodec2_hidl_plugin-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
            ;;
        vendor/lib64/libcodec2_hidl@1.1-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.0.so" "libcodec2_hidl@1.0-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl_plugin.so" "libcodec2_hidl_plugin-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
            ;;
        vendor/lib64/libcodec2_hidl@1.2-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.0.so" "libcodec2_hidl@1.0-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl@1.1.so" "libcodec2_hidl@1.1-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_hidl_plugin.so" "libcodec2_hidl_plugin-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
            ;;
        vendor/lib64/libcodec2_hidl_plugin-v33.so|vendor/lib64/libsfplugin_ccodec_utils-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            ;;
        vendor/lib64/libcodec2_mtk_c2store.so|vendor/lib64/libcodec2_mtk_vdec.so|vendor/lib64/libcodec2_mtk_venc.so|vendor/lib64/libcodec2_vpp_qt_plugin.so|vendor/lib64/libcodec2_vpp_rs_plugin.so|vendor/lib64/libcodec2_soft_mtk_alacdec.so|vendor/lib64/libcodec2_soft_mtk_apedec.so|vendor/lib64/libcodec2_soft_mtk_imaadpcmdec.so|vendor/lib64/libcodec2_soft_mtk_mp3dec.so|vendor/lib64/libcodec2_soft_mtk_msadpcmdec.so|vendor/lib64/libcodec2_soft_mtk_wmadec.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_soft_common.so" "libcodec2_soft_common-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libsfplugin_ccodec_utils.so" "libsfplugin_ccodec_utils-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libstagefright_foundation.so" "libstagefright_foundation-v33.so" "${2}"
            ;;
        vendor/lib64/libcodec2_soft_common-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libcodec2_vndk.so" "libcodec2_vndk-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libsfplugin_ccodec_utils.so" "libsfplugin_ccodec_utils-v33.so" "${2}"
            "${PATCHELF}" --replace-needed "libstagefright_foundation.so" "libstagefright_foundation-v33.so" "${2}"
            ;;
        vendor/lib64/libcodec2_vndk-v33.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libstagefright_foundation.so" "libstagefright_foundation-v33.so" "${2}"
            grep -q "libui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libui_shim.so" "${2}"
            ;;
        vendor/etc/vintf/manifest/manifest_media_c2_V1_1_default.xml)
            [ "$2" = "" ] && return 0
            sed -i 's/1.1/1.2/g' "${2}"
            ;;
        vendor/bin/hw/android.hardware.neuralnetworks@1.3-service-mtk-neuron)
            [ "$2" = "" ] && return 0
            grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
            ;;
        vendor/lib*/libnvram.so|vendor/lib*/libsysenv.so)
            [ "$2" = "" ] && return 0
            grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
            ;;
        vendor/lib64/hw/android.hardware.thermal@2.0-impl.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libutils.so" "libutils-v32.so" "${2}"
            ;;
        vendor/lib64/hw/sensors.mt6833.so)
            [ "$2" = "" ] && return 0
            python3 - "${2}" << 'PYEOF'
import struct, sys
path = sys.argv[1]
with open(path, 'rb') as f:
    data = bytearray(f.read())
# Skip dead MTK WAKE_GESTURE (type 23) registration in SensorListV2::initSensorList()
if struct.unpack_from('<I', data, 0x17a38)[0] in (0x6f00e400, 0x1400002c):
    struct.pack_into('<I', data, 0x17a38, 0x1400002c)
with open(path, 'wb') as f:
    f.write(data)
PYEOF
            ;;
        odm/lib64/oplus.sensors.ssc.so)
            [ "$2" = "" ] && return 0
            python3 - "${2}" << 'PYEOF'
import struct, sys
path = sys.argv[1]
with open(path, 'rb') as f:
    data = bytearray(f.read())
# Map OPlus PICKUP_DETECT (handle 78) to SENSOR_TYPE_PICK_UP_GESTURE (25, WAKE_UP | ONE_SHOT_MODE)
patches = [
    (0x8168, 0xb9002bf6, 0x5280032b),
    (0x816c, 0xb0ffffe8, 0xb9002beb),
    (0x8174, 0xf803c3ff, 0x1280000b),
    (0x8178, 0xf80343ff, 0xb9003beb),
    (0x8180, 0xb0ffffe8, 0x528000ab),
    (0x8184, 0x9115e508, 0x91165508),
    (0x818c, 0x3c8583e3, 0xf90033eb),
    (0xbf50, 0x35002228, 0xb9400c2a),
    (0xbf58, 0x52800929, 0x52800329),
    (0xbf5c, 0x72a00029, 0x3500004a),
    (0xbf60, 0x321f0129, 0x39002429),
]
for off, orig, repl in patches:
    cur = struct.unpack_from('<I', data, off)[0]
    if cur in (orig, repl):
        struct.pack_into('<I', data, off, repl)
with open(path, 'wb') as f:
    f.write(data)
PYEOF
            ;;
        vendor/lib64/libaalservice.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --replace-needed "libsensorndkbridge.so" "libsensorndkbridge-v31.so" "${2}"
            ;;
        vendor/lib64/libwifi-hal-mtk.so)
            [ "$2" = "" ] && return 0
            "${PATCHELF}" --set-soname "libwifi-hal-mtk.so" "${2}"
            ;;
        *_mipi_raw_blade_tuning.so)
            [ "$2" = "" ] && return 0
            for lib in $("${PATCHELF}" --print-needed "${2}" | grep '^libCamera_'); do
                if ! grep -qE "(^|[/-])${lib//./\\.}([;|:]|$)" "${MY_DIR}/proprietary-files.txt"; then
                    "${PATCHELF}" --remove-needed "${lib}" "${2}"
                fi
            done
            ;;
    esac
}

setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}" false "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

if [ -z "${SECTION}" ]; then
    extract_firmware "${MY_DIR}/proprietary-firmware.txt" "${SRC}"
fi

"${MY_DIR}/setup-makefiles.sh"