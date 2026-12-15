#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from blade device
$(call inherit-product, device/realme/blade/device.mk)

# Inherit some common LineageOS stuff
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

-include vendor/lineage-priv/keys/keys.mk

PRODUCT_NAME := lineage_blade
PRODUCT_DEVICE := blade
PRODUCT_BRAND := realme
PRODUCT_MODEL := RMX3612
PRODUCT_MANUFACTURER := realme

PRODUCT_SYSTEM_NAME := RE588DL1
PRODUCT_SYSTEM_DEVICE := RE588DL1

PRODUCT_GMS_CLIENTID_BASE := android-oppo

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="sys_mssi_64_cn_armv82-user 14 UKQ1.230924.001 1760428957432 release-keys" \
    TARGET_DEVICE=$(PRODUCT_SYSTEM_NAME) \
    TARGET_PRODUCT=RMX3612

BUILD_FINGERPRINT := "realme/RMX3612/RE588DL1:14/UKQ1.230924.001/S.205d180_a87d:user/release-keys"
