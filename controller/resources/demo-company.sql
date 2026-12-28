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

INSERT INTO agent (
	id, fingerprint, status, ip, created, requester, username, hostname,
	is_controller, last_connected, version
) VALUES
	(4, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd04',
		1, '192.0.2.14', 1795162500, 'shelf', 'shelf', 'npb-shelf-04',
		0, 1797234900, '0.1.148'),
	(5, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd05',
		1, '192.0.2.15', 1795162500, 'shelf', 'shelf', 'npb-shelf-05',
		0, 1797234900, '0.1.148'),
	(6, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd06',
		1, '192.0.2.16', 1795162500, 'shelf', 'shelf', 'npb-shelf-06',
		0, 1797234900, '0.1.148'),
	(7, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd07',
		1, '192.0.2.17', 1795162500, 'shelf', 'shelf', 'npb-shelf-07',
		0, 1797234900, '0.1.148'),
	(8, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd08',
		1, '192.0.2.18', 1795162500, 'shelf', 'shelf', 'npb-shelf-08',
		0, 1797234900, '0.1.148'),
	(9, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd09',
		1, '192.0.2.19', 1795162500, 'shelf', 'shelf', 'npb-shelf-09',
		0, 1797234900, '0.1.148'),
	(10, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd10',
		1, '192.0.2.20', 1795162500, 'shelf', 'shelf', 'npb-shelf-10',
		0, 1797234900, '0.1.148'),
	(11, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd11',
		1, '192.0.2.21', 1795162500, 'shelf', 'shelf', 'npb-shelf-11',
		0, 1797234900, '0.1.148'),
	(12, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd12',
		1, '192.0.2.22', 1795162500, 'shelf', 'shelf', 'npb-shelf-12',
		0, 1797234900, '0.1.148'),
	(13, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd13',
		1, '192.0.2.23', 1795162500, 'shelf', 'shelf', 'npb-shelf-13',
		0, 1797234900, '0.1.148'),
	(14, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd14',
		1, '192.0.2.24', 1795162500, 'shelf', 'shelf', 'npb-shelf-14',
		0, 1797234900, '0.1.148'),
	(15, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd15',
		1, '192.0.2.25', 1795162500, 'shelf', 'shelf', 'npb-shelf-15',
		0, 1797234900, '0.1.148'),
	(16, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd16',
		1, '192.0.2.26', 1795162500, 'shelf', 'shelf', 'npb-shelf-16',
		0, 1797234900, '0.1.148'),
	(17, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd17',
		1, '192.0.2.27', 1795162500, 'shelf', 'shelf', 'npb-shelf-17',
		0, 1797234900, '0.1.148'),
	(18, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd18',
		1, '192.0.2.28', 1795162500, 'shelf', 'shelf', 'npb-shelf-18',
		0, 1797234900, '0.1.148'),
	(19, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd19',
		1, '192.0.2.29', 1795162500, 'shelf', 'shelf', 'npb-shelf-19',
		0, 1797234900, '0.1.148'),
	(20, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd20',
		1, '192.0.2.30', 1795162500, 'shelf', 'shelf', 'npb-shelf-20',
		0, 1797234900, '0.1.148'),
	(21, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd21',
		1, '192.0.2.31', 1795162500, 'shelf', 'shelf', 'npb-shelf-21',
		0, 1797234900, '0.1.148'),
	(22, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd22',
		1, '192.0.2.32', 1795162500, 'shelf', 'shelf', 'npb-shelf-22',
		0, 1797234900, '0.1.148'),
	(23, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd23',
		1, '192.0.2.33', 1795162500, 'shelf', 'shelf', 'npb-shelf-23',
		0, 1797234900, '0.1.148'),
	(24, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd24',
		1, '192.0.2.34', 1795162500, 'shelf', 'shelf', 'npb-shelf-24',
		0, 1797234900, '0.1.148'),
	(25, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd25',
		1, '192.0.2.35', 1795162500, 'shelf', 'shelf', 'npb-shelf-25',
		0, 1797234900, '0.1.148'),
	(26, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd26',
		1, '192.0.2.36', 1795162500, 'shelf', 'shelf', 'npb-shelf-26',
		0, 1797234900, '0.1.148'),
	(27, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd27',
		1, '192.0.2.37', 1795162500, 'shelf', 'shelf', 'npb-shelf-27',
		0, 1797234900, '0.1.148');

INSERT INTO system_info (
	id, agent_id, hostname, uuid, cpu_type, cpu_brand,
	cpu_physical_cores, cpu_logical_cores, physical_memory,
	hardware_vendor, hardware_model, computer_name, local_hostname,
	added_dt, updated_dt
) VALUES
	(4, 4, 'npb-shelf-04', 'shelf-uuid-4', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-04', 'npb-shelf-04',
		1795162500, 1797234900),
	(5, 5, 'npb-shelf-05', 'shelf-uuid-5', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-05', 'npb-shelf-05',
		1795162500, 1797234900),
	(6, 6, 'npb-shelf-06', 'shelf-uuid-6', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-06', 'npb-shelf-06',
		1795162500, 1797234900),
	(7, 7, 'npb-shelf-07', 'shelf-uuid-7', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-07', 'npb-shelf-07',
		1795162500, 1797234900),
	(8, 8, 'npb-shelf-08', 'shelf-uuid-8', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-08', 'npb-shelf-08',
		1795162500, 1797234900),
	(9, 9, 'npb-shelf-09', 'shelf-uuid-9', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-09', 'npb-shelf-09',
		1795162500, 1797234900),
	(10, 10, 'npb-shelf-10', 'shelf-uuid-10', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-10', 'npb-shelf-10',
		1795162500, 1797234900),
	(11, 11, 'npb-shelf-11', 'shelf-uuid-11', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-11', 'npb-shelf-11',
		1795162500, 1797234900),
	(12, 12, 'npb-shelf-12', 'shelf-uuid-12', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-12', 'npb-shelf-12',
		1795162500, 1797234900),
	(13, 13, 'npb-shelf-13', 'shelf-uuid-13', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-13', 'npb-shelf-13',
		1795162500, 1797234900),
	(14, 14, 'npb-shelf-14', 'shelf-uuid-14', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-14', 'npb-shelf-14',
		1795162500, 1797234900),
	(15, 15, 'npb-shelf-15', 'shelf-uuid-15', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-15', 'npb-shelf-15',
		1795162500, 1797234900),
	(16, 16, 'npb-shelf-16', 'shelf-uuid-16', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-16', 'npb-shelf-16',
		1795162500, 1797234900),
	(17, 17, 'npb-shelf-17', 'shelf-uuid-17', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-17', 'npb-shelf-17',
		1795162500, 1797234900),
	(18, 18, 'npb-shelf-18', 'shelf-uuid-18', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-18', 'npb-shelf-18',
		1795162500, 1797234900),
	(19, 19, 'npb-shelf-19', 'shelf-uuid-19', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-19', 'npb-shelf-19',
		1795162500, 1797234900),
	(20, 20, 'npb-shelf-20', 'shelf-uuid-20', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-20', 'npb-shelf-20',
		1795162500, 1797234900),
	(21, 21, 'npb-shelf-21', 'shelf-uuid-21', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-21', 'npb-shelf-21',
		1795162500, 1797234900),
	(22, 22, 'npb-shelf-22', 'shelf-uuid-22', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-22', 'npb-shelf-22',
		1795162500, 1797234900),
	(23, 23, 'npb-shelf-23', 'shelf-uuid-23', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-23', 'npb-shelf-23',
		1795162500, 1797234900),
	(24, 24, 'npb-shelf-24', 'shelf-uuid-24', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-24', 'npb-shelf-24',
		1795162500, 1797234900),
	(25, 25, 'npb-shelf-25', 'shelf-uuid-25', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-25', 'npb-shelf-25',
		1795162500, 1797234900),
	(26, 26, 'npb-shelf-26', 'shelf-uuid-26', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-26', 'npb-shelf-26',
		1795162500, 1797234900),
	(27, 27, 'npb-shelf-27', 'shelf-uuid-27', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-27', 'npb-shelf-27',
		1795162500, 1797234900);

INSERT INTO os_version (
	id, agent_id, name, version, major, minor, patch, build,
	platform, platform_like, codename, arch,
	pkgs_updated, pkgs_status, reboot_required, added_dt, updated_dt
) VALUES
	(4, 4, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(5, 5, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(6, 6, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(7, 7, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(8, 8, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(9, 9, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(10, 10, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(11, 11, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(12, 12, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(13, 13, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(14, 14, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(15, 15, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(16, 16, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(17, 17, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(18, 18, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(19, 19, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(20, 20, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(21, 21, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(22, 22, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(23, 23, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(24, 24, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(25, 25, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(26, 26, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(27, 27, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900);

INSERT INTO cpu_info (
	id, agent_id, model, manufacturer, number_of_cores, logical_processors,
	current_clock_speed, max_clock_speed, socket_designation
) VALUES
	(4, 4, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(5, 5, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(6, 6, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(7, 7, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(8, 8, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(9, 9, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(10, 10, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(11, 11, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(12, 12, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(13, 13, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(14, 14, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(15, 15, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(16, 16, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(17, 17, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(18, 18, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(19, 19, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(20, 20, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(21, 21, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(22, 22, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(23, 23, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(24, 24, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(25, 25, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(26, 26, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(27, 27, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0');

INSERT INTO uptime (
	id, agent_id, days, hours, minutes, seconds, total_seconds
) VALUES
	(4, 4, 3, 1, 0, 0, 262800),
	(5, 5, 3, 1, 0, 0, 262800),
	(6, 6, 3, 1, 0, 0, 262800),
	(7, 7, 3, 1, 0, 0, 262800),
	(8, 8, 3, 1, 0, 0, 262800),
	(9, 9, 3, 1, 0, 0, 262800),
	(10, 10, 3, 1, 0, 0, 262800),
	(11, 11, 3, 1, 0, 0, 262800),
	(12, 12, 3, 1, 0, 0, 262800),
	(13, 13, 3, 1, 0, 0, 262800),
	(14, 14, 3, 1, 0, 0, 262800),
	(15, 15, 3, 1, 0, 0, 262800),
	(16, 16, 3, 1, 0, 0, 262800),
	(17, 17, 3, 1, 0, 0, 262800),
	(18, 18, 3, 1, 0, 0, 262800),
	(19, 19, 3, 1, 0, 0, 262800),
	(20, 20, 3, 1, 0, 0, 262800),
	(21, 21, 3, 1, 0, 0, 262800),
	(22, 22, 3, 1, 0, 0, 262800),
	(23, 23, 3, 1, 0, 0, 262800),
	(24, 24, 3, 1, 0, 0, 262800),
	(25, 25, 3, 1, 0, 0, 262800),
	(26, 26, 3, 1, 0, 0, 262800),
	(27, 27, 3, 1, 0, 0, 262800);

INSERT INTO monitor_service (
	id, check_id, check_name, service_description, enabled
) VALUES
	(5, 0, 'check_memory', 'Memory', 1),
	(6, 0, 'check_ntp', 'NTP', 1),
	(7, 0, 'check_users', 'Logged in users', 1),
	(8, 0, 'check_procs', 'Processes', 1),
	(9, 0, 'check_ssh', 'SSH', 1),
	(10, 0, 'check_http', 'HTTP', 1),
	(11, 0, 'check_dns', 'DNS', 1),
	(12, 0, 'check_smtp', 'SMTP', 1),
	(13, 0, 'check_apt', 'APT updates', 1),
	(14, 0, 'check_raid', 'RAID', 1),
	(15, 0, 'check_temp', 'Temperature', 1),
	(16, 0, 'check_ups', 'UPS', 1);

INSERT INTO monitor_check (
	id, agent_id, check_name
) VALUES
	(8, 4, 'check_disk'), (9, 4, 'check_load'),
	(10, 5, 'check_disk'), (11, 5, 'check_load'),
	(12, 6, 'check_disk'), (13, 6, 'check_load'),
	(14, 7, 'check_disk'), (15, 7, 'check_load'),
	(16, 8, 'check_disk'), (17, 8, 'check_load'),
	(18, 9, 'check_disk'), (19, 9, 'check_load'),
	(20, 10, 'check_disk'), (21, 10, 'check_load'),
	(22, 11, 'check_disk'), (23, 11, 'check_load'),
	(24, 12, 'check_disk'), (25, 12, 'check_load'),
	(26, 13, 'check_disk'), (27, 13, 'check_load'),
	(28, 14, 'check_disk'), (29, 14, 'check_load'),
	(30, 15, 'check_disk'), (31, 15, 'check_load'),
	(32, 16, 'check_disk'), (33, 16, 'check_load'),
	(34, 17, 'check_disk'), (35, 17, 'check_load'),
	(36, 18, 'check_disk'), (37, 18, 'check_load'),
	(38, 19, 'check_disk'), (39, 19, 'check_load'),
	(40, 20, 'check_disk'), (41, 20, 'check_load'),
	(42, 21, 'check_disk'), (43, 21, 'check_load'),
	(44, 22, 'check_disk'), (45, 22, 'check_load'),
	(46, 23, 'check_disk'), (47, 23, 'check_load'),
	(48, 24, 'check_disk'), (49, 24, 'check_load'),
	(50, 25, 'check_disk'), (51, 25, 'check_load'),
	(52, 26, 'check_disk'), (53, 26, 'check_load'),
	(54, 27, 'check_disk'), (55, 27, 'check_load'),
	(56, 2, 'check_memory'),
	(57, 2, 'check_ntp'),
	(58, 2, 'check_users'),
	(59, 2, 'check_procs'),
	(60, 2, 'check_ssh'),
	(61, 2, 'check_http'),
	(62, 2, 'check_dns'),
	(63, 2, 'check_smtp'),
	(64, 2, 'check_apt'),
	(65, 2, 'check_raid'),
	(66, 2, 'check_temp'),
	(67, 2, 'check_ups');

INSERT INTO monitor_state (
	id, agent_id, service_id, current_state, hard_state,
	observed_ts, received_ts, last_state_change_ts, last_hard_change_ts,
	issue_since_ts, plugin_output
) VALUES
	(6, 4, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 22% used'),
	(7, 5, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 23% used'),
	(8, 6, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 24% used'),
	(9, 7, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 25% used'),
	(10, 8, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 26% used'),
	(11, 9, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 27% used'),
	(12, 10, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 28% used'),
	(13, 11, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 29% used'),
	(14, 12, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 30% used'),
	(15, 13, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 31% used'),
	(16, 14, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 32% used'),
	(17, 15, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 33% used'),
	(18, 16, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 34% used'),
	(19, 17, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 35% used'),
	(20, 18, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 36% used'),
	(21, 19, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 37% used'),
	(22, 20, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 38% used'),
	(23, 21, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 39% used'),
	(24, 22, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 40% used'),
	(25, 23, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 41% used'),
	(26, 24, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 42% used'),
	(27, 25, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 43% used'),
	(28, 26, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 44% used'),
	(29, 27, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 45% used');

INSERT INTO script (
	id, script_repository_id, path, platform, app, action, description, body,
	added_dt, updated_dt
) VALUES
	(6, 1, 'bin/demo-06.sh', 'linux', 'shell', 'demo-06', 'Demo resolution 06', 'echo demo-06', 1795162500, 1797234900),
	(7, 1, 'bin/demo-07.sh', 'linux', 'shell', 'demo-07', 'Demo resolution 07', 'echo demo-07', 1795162500, 1797234900),
	(8, 1, 'bin/demo-08.sh', 'linux', 'shell', 'demo-08', 'Demo resolution 08', 'echo demo-08', 1795162500, 1797234900),
	(9, 1, 'bin/demo-09.sh', 'linux', 'shell', 'demo-09', 'Demo resolution 09', 'echo demo-09', 1795162500, 1797234900),
	(10, 1, 'bin/demo-10.sh', 'linux', 'shell', 'demo-10', 'Demo resolution 10', 'echo demo-10', 1795162500, 1797234900),
	(11, 1, 'bin/demo-11.sh', 'linux', 'shell', 'demo-11', 'Demo resolution 11', 'echo demo-11', 1795162500, 1797234900),
	(12, 1, 'bin/demo-12.sh', 'linux', 'shell', 'demo-12', 'Demo resolution 12', 'echo demo-12', 1795162500, 1797234900),
	(13, 1, 'bin/demo-13.sh', 'linux', 'shell', 'demo-13', 'Demo resolution 13', 'echo demo-13', 1795162500, 1797234900),
	(14, 1, 'bin/demo-14.sh', 'linux', 'shell', 'demo-14', 'Demo resolution 14', 'echo demo-14', 1795162500, 1797234900),
	(15, 1, 'bin/demo-15.sh', 'linux', 'shell', 'demo-15', 'Demo resolution 15', 'echo demo-15', 1795162500, 1797234900),
	(16, 1, 'bin/demo-16.sh', 'linux', 'shell', 'demo-16', 'Demo resolution 16', 'echo demo-16', 1795162500, 1797234900),
	(17, 1, 'bin/demo-17.sh', 'linux', 'shell', 'demo-17', 'Demo resolution 17', 'echo demo-17', 1795162500, 1797234900),
	(18, 1, 'bin/demo-18.sh', 'linux', 'shell', 'demo-18', 'Demo resolution 18', 'echo demo-18', 1795162500, 1797234900),
	(19, 1, 'bin/demo-19.sh', 'linux', 'shell', 'demo-19', 'Demo resolution 19', 'echo demo-19', 1795162500, 1797234900),
	(20, 1, 'bin/demo-20.sh', 'linux', 'shell', 'demo-20', 'Demo resolution 20', 'echo demo-20', 1795162500, 1797234900),
	(21, 1, 'bin/demo-21.sh', 'linux', 'shell', 'demo-21', 'Demo resolution 21', 'echo demo-21', 1795162500, 1797234900),
	(22, 1, 'bin/demo-22.sh', 'linux', 'shell', 'demo-22', 'Demo resolution 22', 'echo demo-22', 1795162500, 1797234900),
	(23, 1, 'bin/demo-23.sh', 'linux', 'shell', 'demo-23', 'Demo resolution 23', 'echo demo-23', 1795162500, 1797234900),
	(24, 1, 'bin/demo-24.sh', 'linux', 'shell', 'demo-24', 'Demo resolution 24', 'echo demo-24', 1795162500, 1797234900),
	(25, 1, 'bin/demo-25.sh', 'linux', 'shell', 'demo-25', 'Demo resolution 25', 'echo demo-25', 1795162500, 1797234900),
	(26, 1, 'bin/demo-26.sh', 'linux', 'shell', 'demo-26', 'Demo resolution 26', 'echo demo-26', 1795162500, 1797234900),
	(27, 1, 'bin/demo-27.sh', 'linux', 'shell', 'demo-27', 'Demo resolution 27', 'echo demo-27', 1795162500, 1797234900),
	(28, 1, 'bin/demo-28.sh', 'linux', 'shell', 'demo-28', 'Demo resolution 28', 'echo demo-28', 1795162500, 1797234900),
	(29, 1, 'bin/demo-29.sh', 'linux', 'shell', 'demo-29', 'Demo resolution 29', 'echo demo-29', 1795162500, 1797234900),
	(30, 1, 'bin/demo-30.sh', 'linux', 'shell', 'demo-30', 'Demo resolution 30', 'echo demo-30', 1795162500, 1797234900);

INSERT INTO monitor_resolution (
	id, check_id, check_name, script_id, is_automatic, added_dt, updated_dt
) VALUES
	(2, 0, 'check_disk', 6, 0, 1795162500, 1797234900),
	(3, 0, 'check_disk', 7, 0, 1795162500, 1797234900);
