<?php
// GET /skybreaker/api/stats.php?k=<ADMIN_KEY>[&format=html]
require_once __DIR__ . '/_common.php';
header("Cache-Control: no-store, no-cache, must-revalidate, private");
header("X-Cache-Enabled: False");
sbRequireAdmin();
$db = getDB();
$q = fn($sql, $a = []) => (function() use ($db, $sql, $a) { $s = $db->prepare($sql); $s->execute($a); return $s->fetchAll(PDO::FETCH_ASSOC); })();
$one = fn($sql) => $q($sql)[0] ?? [];
$out = [];
$out['totals'] = $one("SELECT COUNT(*) players,
  SUM(last_seen >= NOW() - INTERVAL 1 DAY) active_1d, SUM(last_seen >= NOW() - INTERVAL 7 DAY) active_7d,
  SUM(first_seen >= CURDATE()) new_today, SUM(runs) runs, SUM(deaths) deaths, SUM(sectors_cleared) sectors_cleared,
  MAX(best_sector) top_sector, MAX(best_score) top_score, SUM(money_spent) money_spent FROM sb_players");
$out['daily'] = $q("SELECT d day,
  (SELECT COUNT(*) FROM sb_players WHERE DATE(first_seen)=d) new_players,
  (SELECT COUNT(DISTINCT player_id) FROM sb_events WHERE DATE(created_at)=d) active_players,
  (SELECT COUNT(*) FROM sb_events WHERE name='run_start' AND DATE(created_at)=d) runs
  FROM (SELECT DISTINCT DATE(created_at) d FROM sb_events WHERE created_at >= NOW() - INTERVAL 30 DAY) x ORDER BY d DESC");
$out['funnel'] = $q("SELECT s.n sector, COUNT(p.player_id) players_reached
  FROM (SELECT 1 n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9 UNION SELECT 10
        UNION SELECT 11 UNION SELECT 12 UNION SELECT 13 UNION SELECT 14 UNION SELECT 15 UNION SELECT 16 UNION SELECT 17 UNION SELECT 18 UNION SELECT 19 UNION SELECT 20) s
  LEFT JOIN sb_players p ON p.best_sector + 1 >= s.n GROUP BY s.n ORDER BY s.n");
$lv = "ROUND(AVG(JSON_EXTRACT(data,'$.w[0]')),1) phaser_lvl, ROUND(AVG(JSON_EXTRACT(data,'$.w[1]')),1) beam_lvl,
       ROUND(AVG(JSON_EXTRACT(data,'$.w[2]')),1) missile_lvl, ROUND(AVG(money)) avg_money,
       ROUND(AVG(JSON_EXTRACT(data,'$.torp_max')),1) torp_slots, ROUND(AVG(JSON_EXTRACT(data,'$.cells')),1) energy_cells,
       ROUND(AVG(JSON_EXTRACT(data,'$.t')),0) avg_secs";
$out['sector_clears'] = $q("SELECT sector, COUNT(*) clears, $lv FROM sb_events WHERE name='sector_complete' GROUP BY sector ORDER BY sector");
$out['deaths'] = $q("SELECT sector, COUNT(*) deaths, SUM(JSON_EXTRACT(data,'$.boss')=true) in_boss, $lv FROM sb_events WHERE name='death' GROUP BY sector ORDER BY sector");
$out['game_overs'] = $q("SELECT sector, COUNT(*) n, ROUND(AVG(score)) avg_score FROM sb_events WHERE name='game_over' GROUP BY sector ORDER BY sector");
$out['quits_mid_run'] = $q("SELECT sector, COUNT(*) n FROM sb_events WHERE name IN ('run_quit','app_background') GROUP BY sector ORDER BY sector");
$out['shop'] = $q("SELECT JSON_UNQUOTE(JSON_EXTRACT(data,'$.item')) item, COUNT(*) bought, SUM(JSON_EXTRACT(data,'$.price')) spent,
  ROUND(AVG(sector),1) avg_sector FROM sb_events WHERE name='shop_purchase' GROUP BY item ORDER BY bought DESC");
$out['weapon_use_secs'] = $one("SELECT ROUND(SUM(JSON_EXTRACT(data,'$.fire[0]'))) phaser, ROUND(SUM(JSON_EXTRACT(data,'$.fire[1]'))) beam,
  ROUND(SUM(JSON_EXTRACT(data,'$.fire[2]'))) missile, SUM(JSON_EXTRACT(data,'$.torps')) torpedoes_fired
  FROM sb_events WHERE name IN ('sector_complete','death','run_quit','app_background')");
$out['settings'] = $q("SELECT JSON_UNQUOTE(JSON_EXTRACT(data,'$.side')) side, JSON_UNQUOTE(JSON_EXTRACT(data,'$.fire_mode')) fire_mode,
  COUNT(DISTINCT player_id) players FROM sb_events WHERE name='session_start' GROUP BY side, fire_mode");
$out['platforms'] = $q("SELECT platform, app_version, COUNT(*) players FROM sb_players GROUP BY platform, app_version ORDER BY players DESC");
$out['leaderboard_all_time'] = $q("SELECT r.player_id, COALESCE(n.name, CONCAT('Pilot-', UPPER(SUBSTRING(REPLACE(r.player_id,'-',''),1,4)))) name,
  n.status, MAX(r.score) best, MAX(r.sector) sector, COUNT(*) runs FROM sb_runs r LEFT JOIN sb_names n ON n.player_id=r.player_id
  WHERE r.finished_at IS NOT NULL AND r.flagged=0 GROUP BY r.player_id ORDER BY best DESC LIMIT 50");
$out['flagged_runs'] = $q("SELECT run_token, player_id, score, sector, flag_reason, started_at, finished_at FROM sb_runs WHERE flagged=1 ORDER BY finished_at DESC LIMIT 50");
$out['name_reports'] = $q("SELECT name, target, COUNT(DISTINCT reporter) reporters, MAX(auto_reset) auto_reset, MAX(created_at) last_report
  FROM sb_reports GROUP BY target, name ORDER BY last_report DESC LIMIT 50");
$out['pilot_names'] = $q("SELECT player_id, name, status, updated_at FROM sb_names ORDER BY updated_at DESC LIMIT 100");
$out['challenges'] = $q("SELECT c.code, c.score, c.sector, c.created_at, (SELECT COUNT(*) FROM sb_runs r WHERE r.challenge_code=c.code AND r.finished_at IS NOT NULL) attempts
  FROM sb_challenges c ORDER BY c.created_at DESC LIMIT 50");
if (($_GET['format'] ?? '') !== 'html') { header('Content-Type: application/json'); echo json_encode($out, JSON_PRETTY_PRINT); exit; }
header('Content-Type: text/html; charset=utf-8');
$h = fn($s) => htmlspecialchars((string)$s, ENT_QUOTES);
echo "<!doctype html><meta name=viewport content='width=device-width,initial-scale=1'><title>Skybreaker stats</title>
<style>body{font:14px system-ui;background:#0b1020;color:#dfe8ff;margin:16px}h1{color:#8cf}h2{color:#ffd76a;margin-top:28px}
table{border-collapse:collapse;margin:6px 0;max-width:100%;display:block;overflow-x:auto}td,th{padding:4px 10px;border-bottom:1px solid #253055;text-align:right}
th{color:#8cf}td:first-child,th:first-child{text-align:left}</style><h1>Skybreaker stats</h1>";
foreach ($out as $title => $rows) {
    echo "<h2>" . $h(str_replace('_', ' ', $title)) . "</h2>";
    if (!$rows) { echo "<p>no data yet</p>"; continue; }
    if (!isset($rows[0])) $rows = [$rows];
    echo "<table><tr>"; foreach (array_keys($rows[0]) as $c) echo "<th>" . $h($c) . "</th>"; echo "</tr>";
    foreach ($rows as $r) { echo "<tr>"; foreach ($r as $v) echo "<td>" . $h($v) . "</td>"; echo "</tr>"; }
    echo "</table>";
}
