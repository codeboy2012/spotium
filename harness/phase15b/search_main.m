#import <Foundation/Foundation.h>
#import "Settings/SGSearchIndex.h"

static int failures;
static void check(BOOL ok, NSString *name) {
    printf("%s %s\n", ok ? "PASS" : "FAIL", name.UTF8String);
    if (!ok) failures++;
}

static SGSearchEntry *entry(NSString *title, NSString *subtitle, NSString *page, NSString *section) {
    return [[SGSearchEntry alloc] initWithTitle:title subtitle:subtitle pageTitle:page sectionTitle:section];
}

int main(void) {
    @autoreleasepool {
        check([SGSearchFold(@"  Café   NAÏVE ") isEqualToString:@"cafe naive"], @"fold lowercases, strips accents and collapses spaces");

        SGSearchEntry *alphabet = entry(@"Alphabet", @"Script for the readings", @"Player › Lyrics › Pronunciation", nil);
        SGSearchEntry *pronunciation = entry(@"Pronunciation", @"Readings under the lyric words", @"Player › Lyrics", nil);
        SGSearchEntry *meanings = entry(@"Line meanings", @"Explanations from Genius", @"Player › Lyrics", nil);
        SGSearchEntry *search = entry(@"Search all settings", nil, @"Mod Settings", nil);
        SGSearchEntry *language = entry(@"App language", @"Spotify's language", @"Mod Info", nil);
        SGSearchEntry *cafe = entry(@"Café mode", nil, @"Appearance", @"Look");
        NSArray<SGSearchEntry *> *all = @[alphabet, pronunciation, meanings, search, language, cafe];

        check([alphabet.path isEqualToString:@"Player › Lyrics › Pronunciation"], @"entry path uses page titles");
        check([cafe.path isEqualToString:@"Appearance › Look"], @"entry path includes the section");
        check([entry(@"Solo", nil, @"Page", nil).path isEqualToString:@"Page"], @"entry path drops a missing section");

        check(SGSearchEntriesMatching(all, @"").count == 0, @"empty query matches nothing");
        check(SGSearchEntriesMatching(all, @"   ").count == 0, @"whitespace query matches nothing");
        check(SGSearchEntriesMatching(all, @"zzzz").count == 0, @"unknown word matches nothing");

        NSArray<SGSearchEntry *> *hits = SGSearchEntriesMatching(all, @"alphabet");
        check(hits.count == 1 && hits.firstObject == alphabet, @"title match finds the row");

        hits = SGSearchEntriesMatching(all, @"genius");
        check(hits.count == 1 && hits.firstObject == meanings, @"subtitle match finds the row");

        hits = SGSearchEntriesMatching(all, @"pronunciation");
        check(hits.count == 2 && hits.firstObject == pronunciation && hits[1] == alphabet,
              @"page title matches and an exact title ranks before a path match");

        hits = SGSearchEntriesMatching(all, @"hangul");
        check(hits.count == 0, @"an option name that is not a row title is not matched");

        hits = SGSearchEntriesMatching(all, @"cafe");
        check(hits.count == 1 && hits.firstObject == cafe, @"diacritic-insensitive query matches");

        hits = SGSearchEntriesMatching(all, @"readings script");
        check(hits.count == 1 && hits.firstObject == alphabet, @"every query word must match across fields");

        hits = SGSearchEntriesMatching(all, @"app lang");
        check(hits.count == 1 && hits.firstObject == language, @"title word prefixes match");

        // Prefix before substring before other fields, then alphabetical.
        SGSearchEntry *prefix = entry(@"Shuffle", nil, @"Player", nil);
        SGSearchEntry *inside = entry(@"Smart shuffle", nil, @"Player", nil);
        SGSearchEntry *other = entry(@"Queue", @"Shuffle order", @"Player", nil);
        hits = SGSearchEntriesMatching(@[other, inside, prefix], @"shuffle");
        check(hits.count == 3 && hits[0] == prefix && hits[1] == inside && hits[2] == other,
              @"ranking is prefix, then title substring, then other fields");

        // Matches separated by non-matching entries must not index the score list out of range.
        SGSearchEntry *zetaA = entry(@"Zeta", nil, @"Page", nil);
        SGSearchEntry *middleEntry = entry(@"Other", nil, @"Page", nil);
        SGSearchEntry *zetaB = entry(@"Zeta two", nil, @"Page", nil);
        hits = SGSearchEntriesMatching(@[middleEntry, zetaA, middleEntry, zetaB], @"zeta");
        check(hits.count == 2 && hits[0] == zetaA && hits[1] == zetaB,
              @"non-contiguous matches rank without an out-of-range score");

        printf("search index checks complete, failures: %d\n", failures);
    }
    return failures ? 1 : 0;
}
