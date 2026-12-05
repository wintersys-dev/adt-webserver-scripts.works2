#!/bin/sh
#: Name:        ws.sh
#: Purpose:     This is the script which builds a webserver
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ws.sh [options]
#:              ws.sh [-h|--help]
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

set -x

#Get ourselves orientated so we know where our home is
USER_HOME="$(${AWK} -F: '{ print $1}' /etc/passwd | "${GREP}" "X*X")"
"${ECHO}" 'export HOME="/home/'${USER_HOME}'"' >> /home/${USER_HOME}/.bashrc
"${CHMOD}" 644 /home/${USER_HOME}/.bashrc
"${CHOWN}" ${USER_HOME}:root /home/${USER_HOME}/.bashrc

SERVER_USER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SERVERUSER')"

#comment/amend as you desire
if [ ! -f /root/.vimrc-adt ]
then
	"${ECHO}" "
	color elflord
	set clipboard=unnamedplus
	set mouse=r
	syntax on
	filetype indent on
	set smartindent
	set nobackup
	set fo-=or
	autocmd BufRead,BufWritePre *.sh normal gg=G " > /root/.vimrc-adt

	"${ECHO}" "alias vim='/usr/bin/vim -u /root/.vimrc-adt'" >> /root/.bashrc
	"${ECHO}" "alias vi='/usr/bin/vim -u /root/.vimrc-adt'" >> /root/.bashrc
fi

#Set the intialial permissions for the build
"${FIND}" ${HOME} -not -path '*/\.*' -type d -print0 | xargs -0 chmod 0755 # for directories
"${FIND}" ${HOME} -not -path '*/\.*' -type f -print0 | xargs -0 chmod 0500 # for files
"${CHOWN}" ${SERVER_USER}:root ${HOME}/.ssh
"${CHMOD}" 750 ${HOME}/.ssh

"${ECHO}" 'export HOME=`/bin/cat /home/homedir.dat` && /bin/sh ${@}' > "${RUN}"
"${CHOWN}" ${SERVER_USER}:root "${RUN}"
"${CHMOD}" 750 "${RUN}"
#/bin/echo 'export HOME=`/bin/cat /home/homedir.dat` && /usr/bin/run ${HOME}/application/configuration/ApplicationConfigurationUpdate.sh' > /usr/bin/config
#/bin/chown ${SERVER_USER}:root /usr/bin/config
#/bin/chmod 750 /usr/bin/config
#/bin/echo 'export HOME=`/bin/cat /home/homedir.dat` && /bin/touch ${HOME}/runtime/CONFIG_BEING_CHANGED' > /usr/bin/changing_config
#/bin/chown ${SERVER_USER}:root /usr/bin/changing_config
#/bin/chmod 750 /usr/bin/changing_config
#/bin/echo 'export HOME=`/bin/cat /home/homedir.dat` && /bin/rm ${HOME}/runtime/CONFIG_BEING_CHANGED' > /usr/bin/changed_config
#/bin/chown ${SERVER_USER}:root /usr/bin/changed_config
#/bin/chmod 750 /usr/bin/changed_config

#Set up more operational directories
if [ ! -d ${HOME}/.ssh ]
then
	"${MKDIR}" ${HOME}/.ssh
fi

if [ ! -d ${HOME}/runtime ]
then
	"${MKDIR}" ${HOME}/runtime
	"${CHOWN}" ${SERVER_USER}:${SERVER_USER} ${HOME}/runtime
	"${CHMOD}" 755 ${HOME}/runtime
fi

#First value wins: “The addition of Include /etc/ssh/sshd_config.d/*.conf at the top of the /etc/ssh/sshd_config combined with 'first value wins'”, as noted by ServerFault. Because the included drop-in files are read first, any setting you declare inside sshd_config.d/*.conf takes precedence over the identical setting later down in the main sshd_config file.

"${ECHO}" "PasswordAuthentication no
PermitRootLogin no
KbdInteractiveAuthentication no
AddressFamily inet
LoginGraceTime 60
StrictModes yes
MaxAuthTries 3
MaxSessions 10
PubkeyAuthentication yes
PermitEmptyPasswords no
KerberosAuthentication no
GSSAPIAuthentication no
UsePAM yes
X11Forwarding no" >> /etc/ssh/sshd_config.d/99-hardening.conf

${HOME}/utilities/processing/RunServiceCommand.sh "ssh" restart

"${SED}" -i "s/managed=false/managed=true/" /etc/NetworkManager/NetworkManager.conf
"${ECHO}" "[keyfile]
unmanaged-devices=none" > /usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf
${HOME}/utilities/processing/RunServiceCommand.sh NetworkManager restart

#Setup operational directories if needed
if [ ! -d ${HOME}/logs/initialbuild ]
then
	"${MKDIR}" -p ${HOME}/logs/initialbuild
fi

if [ ! -d ${HOME}/super ]
then
	"${MKDIR}" ${HOME}/super
fi

"${MV}" ${HOME}/utilities/security/Super.sh ${HOME}/super
"${CHMOD}" 400 ${HOME}/super/Super.sh

out_file="initialbuild/webserver-build-out-$(${DATE} | ${SED} 's/ //g')"
exec 1>>${HOME}/logs/${out_file}
err_file="initialbuild/webserver-build-err-$(${DATE} | ${SED} 's/ //g')"
exec 2>>${HOME}/logs/${err_file}

"${SSHD}" -T >  ${HOME}/logs/initialbuild/sshd-initial-settings.log

"${ECHO}" "${0} $(${DATE}): Building a new webserver"

WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
DNS_CHOICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DNSCHOICE')"
APPLICATION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'APPLICATION')"
APPLICATION_LANGUAGE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'APPLICATIONLANGUAGE')"
BUILD_ARCHIVE_CHOICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDARCHIVECHOICE')"
SSL_GENERATION_SERVICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SSLGENERATIONSERVICE')"
GIT_EMAIL_ADDRESS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'GITEMAILADDRESS')"
BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
MACHINE_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MACHINETYPE')"
"${TOUCH}" ${HOME}/${MACHINE_TYPE}
GIT_USER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'GITUSER' | "${SED}" 's/#/ /g')"
ROOT_DOMAIN="$(${ECHO} ${WEBSITE_URL} | ${AWK} -F'.' '{$1=""}1' | "${SED}" 's/^ //g' | "${SED}" 's/ /./g')"

"${TOUCH}" ${HOME}/runtime/BUILD_IN_PROGRESS

#Initialise Git
"${GIT}" config --global user.name "${GIT_USER}"
"${GIT}" config --global user.email ${GIT_EMAIL_ADDRESS}
"${GIT}" config --global init.defaultBranch main
"${GIT}" config --global pull.rebase false

cd ${HOME}

"${ECHO}" "${0} Installing Datastore tools"
${HOME}/services/datastore/InitialiseDatastoreSettings.sh

"${ECHO}" "${0} Activating datastore configuration protocol"
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "DATASTORECONFIGSTYLE" | ${AWK} -F':' '{print $NF}')" = "lightweight" ]
then
	${HOME}/services/datastore/filesystems-sync/lightweight/FileSystemSyncController.sh "/var/lib/adt-config" "config" &
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "DATASTORECONFIGSTYLE" | ${AWK} -F':' '{print $NF}')" = "heavyweight" ]
then
	${HOME}/services/datastore/config/ActivateConfigDatastoreHeavyweight.sh &
fi

"${ECHO}" "${0} $(${DATE}): Setting up the Firewall"
${HOME}/services/security/firewall/SetupFirewall.sh

"${ECHO}" "${0} Enforcing Permissions"
${HOME}/utilities/security/EnforcePermissions.sh "core-only"

cd ${HOME}

"${ECHO}" "${0} Installing the bespoke application"

${HOME}/application/InstallApplication.sh

#If the application failed to install, give it another go
if [ ! -f ${HOME}/runtime/BESPOKE_APPLICATION_INSTALLED ]
then
	${HOME}/application/InstallApplication.sh
fi

if [ ! -f ${HOME}/runtime/BESPOKE_APPLICATION_INSTALLED ]
then
	if [ "$(${HOME}/utilities/config/CheckConfigValue.sh BUILDARCHIVECHOICE:virgin)" = "1" ]
	then
		${HOME}/services/email/SendEmail.sh  "I BELIEVE STRONGLY AN APPLICATION FAILED TO INSTALL" "As this is an an installation of a virgin ${APPLICATION} application please check APPLICATION_INTEGRITY_DIRECTORIES APPLICATION_INTEGRITY_FILES is correct in the descriptor.dat file for the version of ${APPLICATION} you are trying to install"
	else
		${HOME}/services/email/SendEmail.sh "I BELIEVE STRONGLY AN APPLICATION FAILED TO INSTALL" "The application sourcecode from the datastore: ${BUILD_ARCHIVE_CHOICE} has been not been installed or is not online for some reason" "ERROR"
	fi

	exit
fi

"${ECHO}" "${0} Storing database engine type"
webroot_database_engine="$(${CAT} /var/www/html/dbe.dat)"

if [ "${webroot_database_engine}" != "" ]
then
	DATABASE_INSTALLATION_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DATABASEINSTALLATIONTYPE')"

	if [ "${webroot_database_engine}" = "Postgres" ]
	then
		if [ "${DATABASE_INSTALLATION_TYPE}" != "Postgres" ]
		then
			${HOME}/utilities/config/StoreConfigValue.sh "DATABASEINSTALLATIONTYPE" "Postgres"
		fi
	fi

	if [ "${webroot_database_engine}" = "MySQL" ]
	then
		if [ "${DATABASE_INSTALLATION_TYPE}" != "MySQL" ]
		then
			${HOME}/utilities/config/StoreConfigValue.sh "DATABASEINSTALLATIONTYPE" "MySQL"
		fi
	fi
fi

cd ${HOME}

#if ( [ "$(${HOME}/utilities/config/CheckConfigValue.sh PERSISTASSETSTODATASTORE:1)" = "1" ] )
#then
#	/bin/echo "${0} Setup Assets Store"
#	${HOME}/services/datastore/assets/SetupAssetsStore.sh
#fi

"${ECHO}" "${0} Initialising crontab"
${HOME}/services/cron/InitialiseCron.sh

if [ "${SSL_GENERATION_SERVICE}" = "LETSENCRYPT" ]
then
	service_token="lets"
elif [ "${SSL_GENERATION_SERVICE}" = "ZEROSSL" ]
then
	service_token="zero"
fi

ssl_bucket="$(${ECHO} ${WEBSITE_URL} | ${SED} 's/\./-/g')"
ssl_bucket="${ssl_bucket}-${DNS_CHOICE}-${service_token}-ssl"

"${ECHO}" "${0} $(${DATE}): Setting up the SSL certificates and keys"
if [ ! -d ${HOME}/ssl/live/${WEBSITE_URL} ]
then
	"${MKDIR}" -p ${HOME}/ssl/live/${WEBSITE_URL}
fi

"${ECHO}" "${0} Configuring SSL certificate"
count="0"
while [ "${count}" -lt "5" ] && ( [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/fullchain.pem ] || [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/privkey.pem ] )
do
	${HOME}/services/datastore/operations/GetFromDatastore.sh "ssl" "fullchain.pem" ${HOME}/ssl/live/${WEBSITE_URL}
	${HOME}/services/datastore/operations/GetFromDatastore.sh "ssl" "privkey.pem" ${HOME}/ssl/live/${WEBSITE_URL}
	"${CHOWN}" -R www-data:www-data ${HOME}/ssl
	"${CHMOD}" 400 ${HOME}/ssl/live/${WEBSITE_URL}/fullchain.pem ${HOME}/ssl/live/${WEBSITE_URL}/privkey.pem
	count="$((count + 1))"
done

if [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "SSL CERFICICATES NOT SUCCESSFULLY INSTALLED" "The ssl certificates for a webserver have not been successfully installed" "ERROR"
fi

"${ECHO}" "${0} Sending 'successful build' notification email"
${HOME}/services/email/SendEmail.sh "A WEBSERVER HAS BEEN SUCCESSFULLY BUILT" "A Webserver has been successfully built and primed as is rebooting ready for use" "INFO"

${HOME}/utilities/processing/UpdateIPs.sh
${HOME}/utilities/housekeeping/CleanupAfterBuild.sh

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh AUTOSCALED:1)" = "0" ]
then
	"${RM}" ${HOME}/runtime/BUILD_IN_PROGRESS
fi
"${TOUCH}" ${HOME}/runtime/DONT_MESS_WITH_THESE_FILES-SYSTEM_BREAK
"${TOUCH}" ${HOME}/runtime/INITIAL_BUILD_WEBSERVER_ONLINE
"${TOUCH}" ${HOME}/runtime/WEBSERVER_READY

"${ECHO}" "${0} Restarting Webserver"
${HOME}/webserver/RestartWebserver.sh

if [ "${APPLICATION_LANGUAGE}" = "HTML" ]
then
	probe_file="adt-probe.html"
elif [ "${APPLICATION_LANGUAGE}" = "PHP" ]
then
	probe_file="adt-probe.php"
fi

webroot_directory="$(${GREP} "^WEBROOT_DIRECTORY:" ${HOME}/runtime/application.dat | ${AWK} -F':' '{print $NF}')"
webroot_subdirectory="/$(${GREP} "^WEBROOT_SUBDIRECTORY:" ${HOME}/runtime/application.dat | ${AWK} -F':' '{print $NF}')/"
webroot_subdirectory="$(${ECHO} ${webroot_subdirectory} | ${SED} 's;//;/;g')"

if [ -f ${HOME}/webserver/${probe_file} ] && [ ! -f ${webroot_directory}${webroot_subdirectory}${probe_file}  ]
then
	"${CP}" ${HOME}/webserver/${probe_file}  ${webroot_directory}${webroot_subdirectory}${probe_file}
	"${CHOWN}" www-data:www-data  ${webroot_directory}${webroot_subdirectory}${probe_file}
	"${CHMOD}" 440  ${webroot_directory}${webroot_subdirectory}${probe_file}
fi
