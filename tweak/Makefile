TARGET := iphone:clang:latest:16.0
ARCHS := arm64
FINALPACKAGE := 1

# version.txt at the repo root is the one version, bumped by Release Please's release PR. Theos
# stamps PACKAGE_VERSION into the .deb (control has no Version line) and reads it while common.mk
# loads, so it is set above the include.
SG_VERSION := $(or $(shell cat ../version.txt 2>/dev/null),0.0.0)
PACKAGE_VERSION := $(SG_VERSION)

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := spotifyglass

# Every source under Sources/, so a new feature needs no Makefile edit. Shared/Flags/SGFlagList.m
# is generated from the IPA by scripts/extract-flags.py.
spotifyglass_FILES := $(shell find Sources -name '*.m' -o -name '*.x' -o -name '*.swift' | sort)
# Update/testing channel boundary. Production is the default; testing builds fail closed for update
# checks. SG_ENABLE_TESTING_RESOURCES=1 only permits raw testing-resource URLs in a testing build.
SG_UPDATE_CHANNEL ?= production
SG_ENABLE_TESTING_RESOURCES ?= 0
# Development previews show the persistent unstable warning and use the temporary repository for
# update checks and links. Official builds keep the default 0 and never include the warning UI.
SG_DEVELOPMENT_PREVIEW ?= 0
# Build number carried by a development preview (matches the dev.<n> in its IPA name and tag).
SG_DEVELOPMENT_PREVIEW_BUILD ?= 174
spotifyglass_CFLAGS := -fobjc-arc -ISources -DSG_VERSION=\"$(SG_VERSION)\" \
    -DSG_UPDATE_CHANNEL=\"$(SG_UPDATE_CHANNEL)\" -DSG_ENABLE_TESTING_RESOURCES=$(SG_ENABLE_TESTING_RESOURCES) \
    -DSG_DEVELOPMENT_PREVIEW=$(SG_DEVELOPMENT_PREVIEW) \
    -DSG_DEVELOPMENT_PREVIEW_BUILD=$(SG_DEVELOPMENT_PREVIEW_BUILD)
spotifyglass_FRAMEWORKS := UIKit QuartzCore CoreText UniformTypeIdentifiers MediaPlayer CoreImage Metal MetalKit AudioToolbox AVFoundation CoreHaptics Accelerate Security NaturalLanguage CoreMotion Network PhotosUI SystemConfiguration
spotifyglass_LIBRARIES := sqlite3
spotifyglass_LDFLAGS += -liconv
# Runtime swizzling instead of Substrate so the dylib has no extra dependency inside the IPA.
spotifyglass_LOGOS_DEFAULT_GENERATOR := internal

# The audio effects' third-party C (vendor/audio: libbs2b, WDL's EEL2) is built by its own Makefile into a
# static library with its own flags, out of this one's -Werror and with its symbols hidden, into
# vendor/audio/build/ios/, which `clean` leaves alone and later builds only update. Listed as an object file
# it is a prerequisite of the link and linked in; only the two files using it see its headers.
SG_AUDIO := ../vendor/audio
# The Cloudflare Quick Tunnel engine (vendor/cloudflare-tunnel: pure Rust, no cloudflared binary) is
# built by its own Makefile into vendor/cloudflare-tunnel/build/ios/; only WebPlayerTunnel.m sees its header.
SG_TUNNEL := ../vendor/cloudflare-tunnel
spotifyglass_OBJ_FILES := $(SG_AUDIO)/build/ios/libsgaudio.a $(SG_TUNNEL)/build/ios/libspotium_cloudflare_tunnel.a
Sources/Shared/AudioEffects/SGDSPCrossfeed.m_CFLAGS := -isystem $(SG_AUDIO)/libbs2b
Sources/Shared/AudioEffects/SGDSPLiveprog.m_CFLAGS := -isystem $(SG_AUDIO)/wdl/eel2
Sources/Shared/WebPlayer/WebPlayerTunnel.m_CFLAGS := -I$(SG_TUNNEL)/include

include $(THEOS_MAKE_PATH)/tweak.mk

# The library is brought up to date before the tweak's instance builds, so the link finds it current.
spotifyglass.all.tweak.variables: sg-audio sg-cloudflare-tunnel
.PHONY: sg-audio sg-cloudflare-tunnel
sg-audio:
	@$(MAKE) --no-print-directory -C $(SG_AUDIO) PLATFORM=ios
sg-cloudflare-tunnel:
	@$(MAKE) --no-print-directory -C $(SG_TUNNEL) PLATFORM=ios

# The layers of Sources/ stay apart (scripts/check-layers.sh): an import across them fails the build.
# A copy of tweak/ made without the scripts beside it builds unchecked.
before-all::
	@if [ -x ../scripts/check-layers.sh ]; then ../scripts/check-layers.sh Sources; fi
