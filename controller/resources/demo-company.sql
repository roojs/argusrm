-- North Pier Books. Inserts only, after Agent, OsReleases, OSQuery,
-- SQT, and AptSources init_db. Ids are fixed.
-- 1795162500  2026-11-20 08:15 UTC  registered
-- 1796115600  2026-12-01 09:00 UTC  stock export
-- 1797085320  2026-12-12 14:22 UTC  stock disk issue, till task
-- 1797187200  2026-12-13 18:40 UTC  office price-list task
-- 1797234900  2026-12-14 07:55 UTC  last report from the connected machines

INSERT INTO agent (
	id, fingerprint, status, ip, created, requester, username, hostname,
	is_controller, last_connected, version
) VALUES
	(1, 'aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11',
		1, '192.0.2.11', 1795162500, 'alex', 'alex', 'npb-till',
		0, 1797234900, '0.1.148'),
	(2, 'bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22',
		1, '192.0.2.12', 1795162500, 'sam', 'sam', 'npb-office',
		0, 1797234900, '0.1.148'),
	(3, 'cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33',
		1, '192.0.2.13', 1795162500, 'stock', 'stock', 'npb-stock',
		0, 1797085320, '0.1.148');

INSERT INTO os_releases (
	id, short_id, distro, platform, family, name, version,
	major, minor, codename, released, eol, is_lts, updated
) VALUES
	(1, 'debian-12', 'debian', 'debian', 'debian', 'Debian 12', '12',
		12, 0, 'bookworm', '2023-06-10', '2028-06-30', 1, 1797234900),
	(2, 'windows-11', 'windows', 'windows', 'windows', 'Windows 11', '24H2',
		10, 0, '24H2', '2024-10-01', '2029-10-14', 0, 1797234900);

INSERT INTO system_info (
	id, agent_id, hostname, uuid, cpu_type, cpu_brand,
	cpu_physical_cores, cpu_logical_cores, physical_memory,
	hardware_vendor, hardware_model, computer_name, local_hostname,
	added_dt, updated_dt
) VALUES
	(1, 1, 'npb-till', 'till-uuid-1', 'x86_64', 'Intel N100',
		4, 4, 8589934592,
		'Dell', 'OptiPlex Micro', 'npb-till', 'npb-till',
		1795162500, 1797234900),
	(2, 2, 'npb-office', 'office-uuid-2', 'x86_64', 'Intel Core i5-1240P',
		4, 8, 17179869184,
		'Lenovo', 'ThinkPad', 'npb-office', 'npb-office',
		1795162500, 1797234900),
	(3, 3, 'npb-stock', 'stock-uuid-3', 'x86_64', 'AMD Ryzen 5 5600G',
		6, 12, 34359738368,
		'Beelink', 'SER5', 'npb-stock', 'npb-stock',
		1795162500, 1797085320);

INSERT INTO os_version (
	id, agent_id, name, version, major, minor, patch, build,
	platform, platform_like, codename, arch,
	pkgs_updated, pkgs_status, reboot_required, added_dt, updated_dt
) VALUES
	(1, 1, 'Microsoft Windows 11 Pro', '24H2', 10, 0, 0, '26200',
		'windows', 'windows', '24H2', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(2, 2, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(3, 3, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797085320, 0, 0, 1795162500, 1797085320);

INSERT INTO cpu_info (
	id, agent_id, model, manufacturer, number_of_cores, logical_processors,
	current_clock_speed, max_clock_speed, socket_designation
) VALUES
	(1, 1, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(2, 2, 'Intel Core i5-1240P', 'Intel', 4, 8, 1200, 4400, 'CPU0'),
	(3, 3, 'AMD Ryzen 5 5600G', 'AMD', 6, 12, 1400, 4400, 'CPU0');

INSERT INTO uptime (
	id, agent_id, days, hours, minutes, seconds, total_seconds
) VALUES
	(1, 1, 2, 3, 10, 0, 183000),
	(2, 2, 14, 2, 0, 0, 1216800),
	(3, 3, 40, 6, 20, 0, 3482400);

INSERT INTO logged_in_users (
	id, agent_id, type, user, tty, host, time, pid
) VALUES
	(1, 1, 'user', 'alex', 'console', '', 1797234900, 1400),
	(2, 2, 'user', 'sam', 'seat0', '', 1797231000, 2104),
	(3, 3, 'user', 'stock', 'tty1', '', 1797085320, 880);

INSERT INTO interface_addresses (
	id, agent_id, interface, address, mask, type
) VALUES
	(1, 1, 'Ethernet', '192.0.2.11', '255.255.255.0', 'ipv4'),
	(2, 2, 'wlp0s20f3', '192.0.2.12', '255.255.255.0', 'ipv4'),
	(3, 3, 'enp1s0', '192.0.2.13', '255.255.255.0', 'ipv4');

INSERT INTO mounts (
	id, agent_id, device, path, type, blocks, blocks_free, blocks_available, blocks_size
) VALUES
	(1, 1, 'C:', 'C:', 'NTFS', 200000000, 124000000, 124000000, 4096),
	(2, 2, '/dev/nvme0n1p2', '/', 'ext4', 100000000, 59000000, 54000000, 4096),
	(3, 3, '/dev/sda2', '/', 'ext4', 50000000, 30000000, 28000000, 4096),
	(4, 3, '/dev/sdb1', '/srv', 'ext4', 50000000, 3000000, 2000000, 4096);

INSERT INTO programs (
	id, agent_id, source, name, version, publisher, architecture, system_component
) VALUES
	(1, 1, 'programs', 'North Pier Till', '3.4.1', 'North Pier Books', 'x64', '0'),
	(2, 1, 'programs', 'LibreOffice', '24.8.2', 'The Document Foundation', 'x64', '0'),
	(3, 1, 'programs', 'Microsoft Edge', '131.0.2903.86', 'Microsoft Corporation', 'x64', '0');

INSERT INTO deb_packages (
	id, agent_id, name, version, arch, size, status, section, priority
) VALUES
	(1, 2, 'bash', '5.2.15-2+b7', 'amd64', 1760000, 'install ok installed', 'shells', 'required'),
	(2, 2, 'coreutils', '9.1-1', 'amd64', 3200000, 'install ok installed', 'utils', 'required'),
	(3, 2, 'openssh-server', '1:9.2p1-2+deb12u7', 'amd64', 600000, 'install ok installed', 'net', 'optional'),
	(4, 2, 'firefox-esr', '128.5.0esr-1~deb12u1', 'amd64', 72000000, 'install ok installed', 'web', 'optional'),
	(5, 3, 'bash', '5.2.15-2+b2', 'amd64', 1760000, 'install ok installed', 'shells', 'required'),
	(6, 3, 'nginx', '1.22.1-9', 'amd64', 900000, 'install ok installed', 'httpd', 'optional'),
	(7, 3, 'openssl', '3.0.11-1~deb12u2', 'amd64', 1400000, 'install ok installed', 'utils', 'important');

INSERT INTO package_updates (
	id, agent_id, name, since
) VALUES
	(1, 3, 'nginx', 1797085320),
	(2, 3, 'openssl', 1797085320);

INSERT INTO monitor_service (
	id, check_id, check_name, service_description, enabled
) VALUES
	(1, 0, 'check_disk', 'Disk space', 1),
	(2, 0, 'check_load', 'Load average', 1),
	(3, 0, 'check_swap', 'Swap', 1),
	(4, 5, '', '', -1);

INSERT INTO monitor_check (
	id, agent_id, check_name
) VALUES
	(1, 1, 'check_disk'),
	(2, 1, 'check_load'),
	(3, 2, 'check_disk'),
	(4, 2, 'check_load'),
	(5, 2, 'check_swap'),
	(6, 3, 'check_disk'),
	(7, 3, 'check_load');

INSERT INTO monitor_state (
	id, agent_id, service_id, current_state, hard_state,
	observed_ts, received_ts, last_state_change_ts, last_hard_change_ts,
	issue_since_ts, plugin_output
) VALUES
	(1, 1, 1, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'DISK OK - C: 38% used'),
	(2, 2, 1, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'DISK OK - / 41% used'),
	(3, 2, 2, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'OK - load average: 0.21, 0.18, 0.12'),
	(4, 3, 1, 2, 2,
		1797085320, 1797085320, 1797085320, 1797085320,
		1797085320, 'DISK CRITICAL - /srv 94% used'),
	(5, 3, 2, 1, 1,
		1797234900, 1797234900, 1797234900, 1797234900,
		1797234900, 'WARNING - load average: 4.21, 3.10, 2.05');

INSERT INTO task (
	id, name, command, is_draft, is_template, scheduled, completed
) VALUES
	(1, 'Reprint the price list', 'echo price-list', 0, 0, 1797187200, 1797187260),
	(2, 'Clear the till cache', 'echo till-cache', 0, 0, 1797085320, 1797085380),
	(3, 'Export the stock count', 'echo stock-count', 0, 0, 1796115600, 1796115900);

INSERT INTO task_target (
	id, task_id, agent_id, scheduled, started, ended, success
) VALUES
	(1, 1, 2, 1797187200, 1797187200, 1797187260, 0),
	(2, 2, 1, 1797085320, 1797085320, 1797085380, 1),
	(3, 3, 3, 1796115600, 1796115600, 1796115900, 0);

INSERT INTO users (
	id, agent_id, uid, gid, username, description, directory, shell,
	added_dt, updated_dt
) VALUES
	(1, 1, 1000, 1000, 'alex', 'Till', 'C:\\Users\\alex', 'powershell',
		1795162500, 1797234900),
	(2, 2, 1000, 1000, 'sam', 'Office', '/home/sam', '/bin/bash',
		1795162500, 1797234900),
	(3, 3, 1000, 1000, 'stock', 'Stock room', '/home/stock', '/bin/bash',
		1795162500, 1797085320);

INSERT INTO groups (
	id, agent_id, gid, groupname, added_dt, updated_dt
) VALUES
	(1, 1, 1000, 'users', 1795162500, 1797234900),
	(2, 2, 1000, 'users', 1795162500, 1797234900),
	(3, 2, 27, 'sudo', 1795162500, 1797234900),
	(4, 3, 1000, 'users', 1795162500, 1797085320);

INSERT INTO user_groups (
	id, agent_id, uid, gid, added_dt, updated_dt
) VALUES
	(1, 1, 1000, 1000, 1795162500, 1797234900),
	(2, 2, 1000, 1000, 1795162500, 1797234900),
	(3, 2, 1000, 27, 1795162500, 1797234900),
	(4, 3, 1000, 1000, 1795162500, 1797085320);

INSERT INTO script_repository (
	id, name, url, added_dt, updated_dt
) VALUES
	(1, 'North Pier', 'https://example.invalid/north-pier-scripts.git',
		1795162500, 1797234900);

INSERT INTO script (
	id, script_repository_id, path, platform, app, action, description, body,
	added_dt, updated_dt
) VALUES
	(1, 1, 'bin/check_disk.sh', 'linux', 'nrpe', 'check_disk',
		'Report how full the disks are',
		'echo DISK OK',
		1795162500, 1797234900),
	(2, 1, 'bin/reprint-price-list.sh', 'linux', 'shell', 'price-list',
		'Reprint the shop price list',
		'echo price-list',
		1795162500, 1797187200),
	(3, 0, 'bin/clear-till-cache.ps1', 'windows', 'powershell', 'till-cache',
		'Clear the till application cache',
		'Write-Output till-cache',
		1795162500, 1797085320),
	(4, 0, 'linux/apt/remove', 'linux', 'apt', 'remove',
		'apt-get remove',
		'apt-get -y remove',
		1795162500, 1797085320),
	(5, 0, 'linux/dnf/remove', 'linux', 'dnf', 'remove',
		'dnf remove',
		'dnf -y remove',
		1795162500, 1797085320);

INSERT INTO monitor_resolution (
	id, check_id, check_name, script_id, is_automatic, added_dt, updated_dt
) VALUES
	(1, 0, 'check_disk', 1, 0, 1795162500, 1797234900);

INSERT INTO distributable (
	id, name, platform, added_dt, updated_dt
) VALUES
	(1, 'North Pier Till', 'windows', 1795162500, 1797234900),
	(2, 'nginx', 'debian', 1797085320, 1797085320);

INSERT INTO distributable_version (
	id, distributable_id, version, filename, size, added_dt, updated_dt
) VALUES
	(1, 1, '3.4.1', 'NorthPierTill-3.4.1-Setup.exe', 12582912,
		1795162500, 1797234900),
	(2, 2, '1.24.0', 'nginx_1.24.0-1_amd64.deb', 900000,
		1797085320, 1797085320);

INSERT INTO apt_pkg (
	id, name
) VALUES
	(1, 'bash'),
	(2, 'coreutils'),
	(3, 'openssh-client'),
	(4, 'openssh-server'),
	(5, 'firefox-esr'),
	(6, 'libgtk-3-0'),
	(7, 'nginx'),
	(8, 'nginx-common'),
	(9, 'libssl3'),
	(10, 'openssl');

INSERT INTO apt_pkg_depends (
	apt_url_id, pkg_id, depends_pkg_id, constraint_text
) VALUES
	(1, 4, 3, ''),
	(1, 5, 6, ''),
	(1, 7, 8, ''),
	(1, 7, 9, ''),
	(1, 10, 9, '');

INSERT INTO program_class (
	ref, rating
) VALUES
	('programs' || char(10) || 'North Pier Till', 1),
	('programs' || char(10) || 'LibreOffice', 2),
	('programs' || char(10) || 'Microsoft Edge', 3);
