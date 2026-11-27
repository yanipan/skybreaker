<?php
// Skybreaker stats: which players are real, and which are testers or robots.
//
// A player counts as TEST when any of these holds:
//  1. emulator model (sdk_gphone..., "emulator")
//  2. a store-robot fingerprint: an os_version string that is shared by automated
//     scanners (found 20/11/2026: 109 "players" on two phone models, all with
//     os_version 30.2006701342, none of them ever started a run)
//  3. first seen on a platform before that platform was public (testers, store review)
//  4. listed by hand in SB_TEST_PLAYERS
//
// TO MAINTAIN: when a platform goes live in its store, set its date in SB_PUBLIC_SINCE
// (server time, Israel) and upload this file. null = not public, every player is a tester.
// A platform that is not listed counts as public (fail-open).
const SB_PUBLIC_SINCE = [
    'iOS' => null,   // 1.0 waiting for App Review; set the release date here on go-live
];
const SB_ROBOT_OS_VERSIONS = ['30.2006701342'];
const SB_TEST_PLAYERS = [];   // full player_id values of known tester devices

function sbQuoteList(array $values): string {
    return implode(',', array_map(fn($v) => "'" . str_replace("'", "''", (string)$v) . "'", $values));
}

// [reason => SQL condition] in priority order, for the players table aliased $a.
function sbTestReasons(string $a = 'p'): array {
    $r = [];
    if (SB_TEST_PLAYERS) $r['listed tester'] = "$a.player_id IN (" . sbQuoteList(SB_TEST_PLAYERS) . ")";
    $r['emulator'] = "($a.model LIKE 'sdk\\_gphone%' OR LOWER($a.model) LIKE '%emulator%')";
    if (SB_ROBOT_OS_VERSIONS) $r['store robot'] = "$a.os_version IN (" . sbQuoteList(SB_ROBOT_OS_VERSIONS) . ")";
    $pre = [];
    foreach (SB_PUBLIC_SINCE as $platform => $since) {
        $p = sbQuoteList([$platform]);
        $pre[] = $since === null ? "$a.platform = $p" : "($a.platform = $p AND $a.first_seen < " . sbQuoteList([$since]) . ")";
    }
    if ($pre) $r['before public release'] = '(' . implode(' OR ', $pre) . ')';
    return $r;
}

// SQL condition that is true for a REAL player (alias $a).
function sbRealSql(string $a = 'p'): string {
    $conds = array_map(fn($c) => "COALESCE($c, 0)", array_values(sbTestReasons($a)));
    return $conds ? 'NOT (' . implode(' OR ', $conds) . ')' : '1=1';
}

// SQL expression naming why a player is excluded ('real' when it is not).
function sbReasonSql(string $a = 'p'): string {
    $sql = 'CASE';
    foreach (sbTestReasons($a) as $reason => $cond) $sql .= " WHEN COALESCE($cond, 0) THEN " . sbQuoteList([$reason]);
    return $sql . " ELSE 'real' END";
}
