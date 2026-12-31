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

HELPER="${ANDROID_ROOT}/tools/extract-utils/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

function vendor_imports() {
    cat <<EOF >>"$1"
		"device/realme/blade",
		"hardware/lineage/compat",
		"hardware/mediatek",
		"hardware/mediatek/libmtkperf_client",
EOF
}

function lib_to_package_fixup_odm_variants() {
    [ "$2" = "odm" ] || return 1
    case "$1" in
        libcamera_core_hwi | libcdsprpc | libocam_common | liboplus_platform_hwi | libVDBlurless | \
            vendor.oplus.hardware.cammidasservice@1.0 | vendor.oplus.hardware.commondcs@1.0 | \
            vendor.oplus.hardware.performance@1.0 | vendor.oplus.hardware.radio-V1-ndk_platform)
            echo "${1}_odm"
            ;;
        *)
            return 1
            ;;
    esac
}

function lib_to_package_fixup_vendor_variants() {
    [ "$2" = "vendor" ] || return 1
    case "$1" in
        vendor.mediatek.hardware.videotelephony@1.0)
            echo "${1}-vendor"
            ;;
        *)
            return 1
            ;;
    esac
}

function lib_to_package_fixup() {
    lib_to_package_fixup_clang_rt_ubsan_standalone "$1" ||
        lib_to_package_fixup_proto_3_9_1 "$1" ||
        lib_to_package_fixup_odm_variants "$@" ||
        lib_to_package_fixup_vendor_variants "$@"
}

setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}"

write_headers

write_makefiles "${MY_DIR}/proprietary-files.txt" true

write_footers
