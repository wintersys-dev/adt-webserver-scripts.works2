#!/bin/sh
#: Name:        MonitorForOverload.sh
#: Purpose:     This will monitor of the webserver is overloaded or not
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       MonitorForOverload.sh [options]
#:              MonitorForOverload.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
if [ -r /home/homedir.dat ]
then
	HOME="$(cat /home/homedir.dat)"
	[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

	if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
	then
		"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
		exit 0
	fi

fi

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh AUTOSCALEFROMBACKUP:1)" = "1" ]
then
	exit
fi

if [ ! -f ${HOME}/runtime/WEBSERVER_READY ] && [ ! -f ${HOME}/runtime/AUTHENTICATOR_READY ] && [ ! -f ${HOME}/runtime/REVERSEPROXY_READY ]
then
	exit
fi

if [ -f ${HOME}/runtime/WEBSERVER_READY ] && [ "$(${FIND} ${HOME}/runtime/WEBSERVER_READY -type f  -mmin -10)" != "" ]
then
	exit
fi

if [ -f ${HOME}/runtime/AUTHENTICATOR_READY ] && [ "$(${FIND} ${HOME}/runtime/AUTHENTICATOR_READY -type f  -mmin -10)" != "" ]
then
	exit
fi

if [ -f ${HOME}/runtime/REVERSEPROXY_READY  ] && [ "$(${FIND} ${HOME}/runtime/REVERSEPROXY_READY -type f  -mmin -10)" != "" ]
then
	exit
fi

if [ -f ${HOME}/runtime/CPU_OVERLOAD_ACKNOWLEDGED ]
then
	if test "$(${FIND} ${HOME}/runtime/CPU_OVERLOAD_ACKNOWLEDGED -mmin +1440)"
	then
		"${RM}" ${HOME}/runtime/CPU_OVERLOAD_ACKNOWLEDGED
	fi
fi

if [ -f ${HOME}/runtime/LOW_MEMORY_ACKNOWLEDGED ]
then
	if test "$(${FIND} ${HOME}/runtime/LOW_MEMORY_ACKNOWLEDGED -mmin +1440)"
	then
		"${RM}" ${HOME}/runtime/LOW_MEMORY_ACKNOWLEDGED
	fi
fi

if [ -f ${HOME}/runtime/LOW_DISK_ACKNOWLEDGED ]
then
	if test "$(${FIND} ${HOME}/runtime/LOW_DISK_ACKNOWLEDGED -mmin +1440)"
	then
		"${RM}" ${HOME}/runtime/LOW_DISK_ACKNOWLEDGED
	fi
fi

ip="$(${HOME}/utilities/processing/GetPublicIP.sh)"

cpu_usage="$(${SAR} -u 1 30 | ${GREP} "Average" | ${AWK} '{print $NF}' | "${AWK}" -F'.' '{print $1}')"

if [ "${cpu_usage}" -lt "25" ]
then
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${ip}" "overloadedips" "local" "no"
else
	${HOME}/services/datastore/config/wrapper/DeleteFromDatastore.sh "config"  "overloadedips/${ip}" "local"
fi

if [ "${cpu_usage}" -lt "5" ]
then
	if [ ! -f ${HOME}/runtime/CPU_OVERLOAD_ACKNOWLEDGED ]
	then
		"${TOUCH}" ${HOME}/runtime/CPU_OVERLOAD_ACKNOWLEDGED
		${HOME}/services/email/SendEmail.sh "POTENTIAL OVERLOAD CONDITION" "Potential overload on machine with ip ${ip} CPU is only ${cpu_usage}% free" "ERROR"
	fi
fi

free_memory="$(${SAR} -r 1 10 | ${GREP} Average | ${AWK} '{print $2}' | "${AWK}" -F'.' '{print $1}')"

if [ "${free_memory}" -lt "10000" ]
then
	if [ ! -f ${HOME}/runtime/LOW_MEMORY_ACKNOWLEDGED ]
	then
		"${TOUCH}" ${HOME}/runtime/LOW_MEMORY_ACKNOWLEDGED
		${HOME}/services/email/SendEmail.sh "POTENTIAL LOW MEMORY CONDITION" "Potential low memory on machine with ip ${ip} memory is only ${free_memory}% free" "ERROR"
	fi
fi

disk_usage="$(${DF} -h --total | ${GREP} total | ${AWK} '{print $5}' | "${SED}" 's/%//')"

if [ "${disk_usage}" -gt "90" ]
then
	if [ ! -f ${HOME}/runtime/LOW_DISK_ACKNOWLEDGED ]
	then
		"${TOUCH}" ${HOME}/runtime/LOW_DISK_ACKNOWLEDGED
		${HOME}/services/email/SendEmail.sh "POTENTIAL LOW DISK SPACE CONDITION" "Potential low disk space on machine with ip ${ip} disk space is  ${disk_usage}% full" "ERROR"
	fi
fi
