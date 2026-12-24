// AI content (Phase 7; feature CH-DA-07), under either look. Two switches map to Spotify's own AI
// artist badge flags (AIContentCore.h): "AI badge" and "Include likely AI". The flags are read when
// Spotify builds a creator page or a search row, so they apply after a restart.
#import <UIKit/UIKit.h>
#import "AIContentCore.h"

UIViewController *SGAIContentSettingsPage(void);
// What the Mod Settings row reads out: Off, AI only, or AI and likely AI.
NSString *SGAIContentSummary(void);
