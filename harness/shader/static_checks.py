#!/usr/bin/env python3
"""Static checks for the shader workstream.

These guard the architecture's safety and wiring invariants: clean-room Metal source compiled at
runtime, no Workshop/network calls, strict local manifests, audio fed from the existing render
notify even with haptics off, the player integration, and the settings entry point.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "tweak" / "Sources"
failures = []
checks = 0


def check(condition, name, detail=""):
    global checks
    checks += 1
    if not condition:
        failures.append(f"{name}: {detail}" if detail else name)


def text(relative):
    return (SOURCE / relative).read_text()


def contains_all(data, needles, name):
    for needle in needles:
        check(needle in data, f"{name}_contains_{needle}", needle)


def contains_none(data, needles, name):
    for needle in needles:
        check(needle not in data, f"{name}_forbids_{needle}", needle)


shader_dir = SOURCE / "Shared" / "Shader"
files = ["SGShaderTypes.h", "SGShaderDefinition.h", "SGShaderDefinition.m", "SGShaderCatalog.h", "SGShaderCatalog.m",
         "SGShaderAudio.h", "SGShaderAudio.m", "SGShaderLyrics.h", "SGShaderLyrics.m", "SGShaderSource.h", "SGShaderSource.m",
         "SGShaderRenderer.h", "SGShaderRenderer.m", "SGShaderMetalView.h", "SGShaderMetalView.m"]
for name in files:
    check((shader_dir / name).is_file(), f"file_{name}")

source = text("Shared/Shader/SGShaderSource.m")
contains_all(source, ["#include <metal_stdlib>", "vertex SGOut sg_vertex", "fragment float4 sg_prism", "fragment float4 sg_caustics",
                      "fragment float4 sg_pulse", "fragment float4 sg_aurora", "fragment float4 sg_liquid",
                      "texture2d<float> artwork", "sg_coverUV", "sg_vignette"], "msl_source")
contains_none(source, ["#include <chrome", "chroma.pw", "http://", "https://"], "msl_source")

renderer = text("Shared/Shader/SGShaderRenderer.m")
contains_all(renderer, ["newLibraryWithSource", "newRenderPipelineStateWithDescriptor", "nextDrawable", "presentDrawable",
                        "addCompletedHandler", "MTKTextureLoader", "newTextureWithCGImage", "setFragmentTexture",
                        "setFragmentBytes", "drawPrimitives", "_pipelines[SGShaderTemplatePrism]", "failureReason",
                        "Shader drawable is unavailable", "MTLCommandBufferStatusError", "failureHandler"],
             "renderer")
contains_none(renderer, ["NSURLSession", "chroma.pw", "Workshop"], "renderer")
# The completion handler must be added before commit; a later add is a Metal assertion/crash.
commit_index = renderer.index("[commandBuffer commit]")
handler_index = renderer.index("[commandBuffer addCompletedHandler")
check(handler_index < commit_index, "renderer_completion_handler_before_commit", "addCompletedHandler must precede commit")

view = text("Shared/Shader/SGShaderMetalView.m")
contains_all(view, ["SGShaderDidChangeNotification", "UIApplicationDidEnterBackgroundNotification",
                    "NSProcessInfoPowerStateDidChangeNotification", "UIAccessibilityReduceMotionStatusDidChangeNotification",
                    "NSTimer", "frameTimerFired", "updateFrameTimerRate", "startFrameTimer", "stopFrameTimer",
                    "SGShaderAudioRetainWanted", "SGShaderAudioReleaseWanted",
                    "SGShaderAudioReset", "SGShaderLyricsRead", "handleRenderFailure", "self.hidden = YES",
                    "_renderer.failureHandler", 'dispatch_queue_create("spotium.shader.render"', "prepareAsync"], "view")
# Project trap: a CADisplayLink capped at 60 Hz (or lower) drags the player's 120 Hz transitions down.
# The shader loop uses a 30 fps run-loop timer instead of a display link.
contains_none(view, ["[CADisplayLink", "preferredFrameRateRange", "preferredFramesPerSecond"], "view_no_display_link")
# Failure/disabled state must hide the view so the player field below stays visible.
failed_block = view[view.index("- (void)handleRenderFailure"):view.index("- (void)updateAudioWanted")]
check("self.hidden = YES" in failed_block and "[self stopFrameTimer]" in failed_block, "view_failure_falls_back", failed_block[:80])

catalog = text("Shared/Shader/SGShaderCatalog.m")
contains_all(catalog, ['@"spotium"', '@"shaders"', "SGShaderMaxBytes", "SGShaderMaxCustomShaders", "NSURLIsRegularFileKey", "NSURLIsSymbolicLinkKey",
                       "isValidIdentifier", "SGShaderDidChangeNotification", "importShaderData", "exportDataForIdentifier",
                       "removeCustomShaderWithIdentifier", "resetOverridesForIdentifier", "selectRandomShader"], "catalog")
contains_none(catalog, ["NSURLSession", "NSURLConnection", "chroma.pw", "/api/app/"], "catalog")

definition = text("Shared/Shader/SGShaderDefinition.m")
contains_all(definition, ["spotium.shader", "SGShaderMaxBytes", "Unknown manifest key", "kIdentifierPattern", "SGShaderErrorUnsupportedTemplate"], "definition")
contains_none(definition, ["eval(", "NSTask", "dlopen", "UIWebView", "WKWebView"], "definition")

integrity = text("Shared/Haptics/MusicHaptics.x")
contains_all(integrity, ["SGShaderAudioWanted()", "SGShaderAudioFeed(sg_mono, count, sampleRate)", "SGShaderAudioFeedSilence",
                         "if (!listening && !shaderWanted) return noErr;", "if (listening) SGMusicAnalyzerProcess"],
             "music_haptics_integration")
# The old haptics-only early return must be gone: audio is wanted before the haptics gate.
check("if (!atomic_load_explicit(&sg_listening, memory_order_relaxed)) return noErr;\n    if (*flags & kAudioUnitRenderAction_OutputIsSilence)" not in integrity,
      "music_haptics_haptics_only_gate_removed", "shader audio must work with Music Haptics off")

player = text("Redesigned/Player/PlayerField.x")
contains_all(player, ["SGShaderMetalView", "shaderViewIn(", "[field addSubview:view]", "sg_shaderView.paused = state.isPaused",
                      "sg_shaderView.trackIdentifier = track", "setArtworkImage"], "player_integration")

pages = text("App/Pages.m")
contains_all(pages, ["App/ShaderPages.h", "SGShaderSettingsPage()", "SGShaderSummary()", '@"Shaders"'], "player_settings_row")
# Shaders are offered only with the redesigned full-screen player that embeds the shader view.
row_block = pages[pages.index("UIViewController *SGPlayerSettingsPage"):pages.index('return [[SGModPage alloc] initWithTitle:@"Player"')]
else_at = row_block.index("} else {")
shader_at = row_block.index("SGShaderSettingsPage()")
check(shader_at > else_at, "shaders_row_under_redesigned_only", "shader row must be in the redesigned branch")

makefile = (ROOT / "tweak" / "Makefile").read_text()
check(re.search(r"spotifyglass_FRAMEWORKS :=.*\bMetal\b.*\bMetalKit\b", makefile) is not None, "makefile_links_metal_metalkit", "Metal/MetalKit missing")

shader_pages = text("App/ShaderPages.m")
contains_all(shader_pages, ["SGShaderSettingsPage", "SGShaderMetalView", "forcePreview = YES", "UIDocumentPickerViewController",
                            "UIActivityViewController", "resetOverridesForIdentifier", "removeCustomShaderWithIdentifier",
                            "Spotium's Metal templates", "not available here"], "shader_pages")
contains_none(shader_pages, ["NSURLSession", "chroma.pw", "/api/app/", "UIWebView", "WKWebView"], "shader_pages")
# Preview is a real shader view, not a static image.
check("previewView = [[SGShaderMetalView alloc]" in shader_pages, "settings_preview_is_real_shader_view", "")

print(f"static checks: {checks} checks, {len(failures)} failed")
for failure in failures:
    print(f"FAIL {failure}", file=sys.stderr)
sys.exit(1 if failures else 0)
