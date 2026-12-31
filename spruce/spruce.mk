# spruceOS device patches, selected at build time. See spruce/README.md.
#
#    make SPRUCE_DEVICE=<device>          every patch that device uses
#    make HAVE_SPRUCE_<FEATURE>=1         one patch
#    make SPRUCE_DEVICE=a30 HAVE_SPRUCE_SYSFS_RUMBLE=0
#                                         a device, less one patch
#
# With none of these set, the build is stock RetroArch.
# Run "make clean" when changing them: objects are not rebuilt by themselves.

SPRUCE_COMMON := IGM IGM_FILTER_BYPASS PORTRAIT_ROTATION SYSFS_RUMBLE SDL_TOUCH \
                 PANEL_REFRESH
SPRUCE_RK3566 := IGM NO_RESTART DRM_MODE_FALLBACK NO_BRIGHTNESS \
                 NO_MENU_SEARCH BLANK_CHECKERBOARD TMP_PATHS \
                 NO_PIPEWIRE_CAMERA

SPRUCE_FEATURES_universal   := $(SPRUCE_COMMON)
SPRUCE_FEATURES_universal32 := $(SPRUCE_COMMON)
SPRUCE_FEATURES_h700        := $(SPRUCE_COMMON)
SPRUCE_FEATURES_h700-32     := $(SPRUCE_COMMON)
SPRUCE_FEATURES_a133p       := $(SPRUCE_COMMON) A133_VULKAN
SPRUCE_FEATURES_a30         := $(SPRUCE_COMMON) SDL_SKIP_MIYOO_PAD \
                               EVDEV_KEYBOARD SIGCONT_AUDIO
SPRUCE_FEATURES_miyoomini   := IGM_SW
SPRUCE_FEATURES_pixel2      := $(SPRUCE_RK3566) OZONE_SCALE WIDGET_SCALE
SPRUCE_FEATURES_rgds        := $(SPRUCE_RK3566)

ifneq ($(SPRUCE_DEVICE),)
   ifeq ($(SPRUCE_FEATURES_$(SPRUCE_DEVICE)),)
      $(error Unknown SPRUCE_DEVICE "$(SPRUCE_DEVICE)": use one of \
         universal universal32 h700 h700-32 a133p a30 miyoomini pixel2 rgds)
   endif
   $(foreach f,$(SPRUCE_FEATURES_$(SPRUCE_DEVICE)),\
      $(eval HAVE_SPRUCE_$(f) ?= 1))
endif

# Paths and scale of the in-game menu: pixel2, rgds, or empty for common
ifneq ($(filter pixel2 rgds,$(SPRUCE_DEVICE)),)
   SPRUCE_IGM_VARIANT ?= $(SPRUCE_DEVICE)
endif

# The in-game menu is drawn as a widget over the menu's fonts
ifneq ($(HAVE_MENU)$(HAVE_GFX_WIDGETS), 11)
   override HAVE_SPRUCE_IGM = 0
endif

# The filter bypass asks the in-game menu whether it is open
ifneq ($(HAVE_SPRUCE_IGM), 1)
   override HAVE_SPRUCE_IGM_FILTER_BYPASS = 0
endif

$(foreach f,$(sort $(SPRUCE_COMMON) $(SPRUCE_RK3566) A133_VULKAN \
      SDL_SKIP_MIYOO_PAD EVDEV_KEYBOARD SIGCONT_AUDIO IGM_SW \
      OZONE_SCALE WIDGET_SCALE),\
   $(if $(filter 1,$(HAVE_SPRUCE_$(f))),\
      $(eval DEFINES += -DHAVE_SPRUCE_$(f))))

ifeq ($(HAVE_SPRUCE_IGM), 1)
   OBJ += spruce_igm.o
endif
ifeq ($(HAVE_SPRUCE_IGM_SW), 1)
   OBJ += spruce_igm_sw.o
endif
ifneq ($(filter 1,$(HAVE_SPRUCE_IGM) $(HAVE_SPRUCE_IGM_SW)),)
   OBJ += spruce_igm_theme.o \
          spruce_igm_items.o
   ifeq ($(SPRUCE_IGM_VARIANT), pixel2)
      DEFINES += -DIGM_VARIANT_PIXEL2
   endif
   ifeq ($(SPRUCE_IGM_VARIANT), rgds)
      DEFINES += -DIGM_VARIANT_RGDS
   endif
endif

# GCC 9's armhf LTO link loses the per-function FPU these two files ask for
ifneq ($(filter universal32 h700-32,$(SPRUCE_DEVICE)),)
%/hash/lrc_hash.o %/crypto/crypto.o: CFLAGS += -fno-lto
endif
# Nor does it build the audio code's optional NEON for a VFP-only target.
# The other 32-bit devices set their FPU in CFLAGS.
ifeq ($(SPRUCE_DEVICE), universal32)
   DEF_FLAGS += -mfpu=neon
   LDFLAGS   += -mfpu=neon
endif
