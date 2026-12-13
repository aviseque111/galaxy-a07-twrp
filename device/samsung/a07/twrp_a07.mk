#
# Copyright (C) 2025 The Android Open Source Project
# Copyright (C) 2025 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#


$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base.mk)


# Inherit from a07 device
$(call inherit-product, device/samsung/a07/device.mk)

# The device uses logical partitions inside a Samsung super partition.
PRODUCT_USE_DYNAMIC_PARTITIONS := true

PRODUCT_DEVICE := a07
PRODUCT_NAME := twrp_a07
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-A075F
PRODUCT_MANUFACTURER := samsung

PRODUCT_GMS_CLIENTID_BASE := android-samsung

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="a07xx-user 12 SP1A.210812.016 A075FXXU1AYG6 release-keys"

BUILD_FINGERPRINT := samsung/a07xx/a07:12/SP1A.210812.016/A075FXXU1AYG6:user/release-keys
