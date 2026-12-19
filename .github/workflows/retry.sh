# SPDX-License-Identifier: GPL-2.0-or-later
# Sourced by every bash step of kernarium-ios.yml (BASH_ENV): runs a network
# command up to three times, a minute apart, and fails as the last try did.
retry() {
	local attempt status
	for attempt in 1 2 3; do
		"$@" && return 0
		status=$?
		echo "retry: attempt $attempt of 3 failed with status $status: $*" >&2
		[ "$attempt" -lt 3 ] && sleep 60
	done
	return "$status"
}
