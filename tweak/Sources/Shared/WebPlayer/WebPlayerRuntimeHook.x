// Web Player starts its local second-screen server at launch when the switch is on. It never
// captures or plays audio: the page only mirrors the phone's track, progress, controls and lyrics.
#import "Core/SGCore.h"
#import "WebPlayerInternal.h"

%ctor {
    %init;
    dispatch_async(dispatch_get_main_queue(), ^{ SGWebPlayerStartIfEnabled(); });
}
