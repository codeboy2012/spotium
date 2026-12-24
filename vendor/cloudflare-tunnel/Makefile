# The pure-Rust Cloudflare Quick Tunnel engine (README.md), built into one static library per
# platform with flags of its own, out of the tweak's -Werror, into build/<platform>/.
#   make PLATFORM=ios|sim|mac   ->   build/<platform>/libspotium_cloudflare_tunnel.a
# Needs Rust 1.86+ with the matching target installed (rustup target add ...).
PLATFORM ?= ios
CARGO ?= cargo
CARGO_TARGET_DIR ?= build/cargo
# Match the tweak's iOS 16.0 floor so ring's assembly objects do not require a newer OS.
export IPHONEOS_DEPLOYMENT_TARGET := 16.0

ifeq ($(PLATFORM),ios)
  RUST_TARGET := aarch64-apple-ios
else ifeq ($(PLATFORM),sim)
  RUST_TARGET := x86_64-apple-ios
else ifeq ($(PLATFORM),mac)
  RUST_TARGET := x86_64-apple-darwin
else
  $(error PLATFORM is ios, sim or mac)
endif

BUILD := build/$(PLATFORM)
SOURCES := Cargo.toml src/lib.rs upstream/Cargo.toml $(shell find upstream/src -type f) $(wildcard upstream/cf-edge-roots.pem)

$(BUILD)/libspotium_cloudflare_tunnel.a: $(SOURCES) Makefile
	@command -v $(CARGO) >/dev/null 2>&1 || { echo "cloudflare-tunnel: cargo not found. Install Rust 1.86+ and run: rustup target add $(RUST_TARGET)" >&2; exit 1; }
	@mkdir -p $(BUILD)
	@$(CARGO) build --release --target $(RUST_TARGET) --target-dir $(abspath $(CARGO_TARGET_DIR))
	@cp $(CARGO_TARGET_DIR)/$(RUST_TARGET)/release/libspotium_cloudflare_tunnel.a $@

.PHONY: clean
clean:
	rm -rf build
