#!/bin/sh
#: Name:        ConfigureLighttpdForReverseProxy.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (ConfigureLighttpdForReverseProxy.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ConfigureLighttpdForReverseProxy.sh [options]
#:              ConfigureLighttpdForReverseProxy.sh [-h|--help]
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
if [ ! -d ${HOME}/logs/configure_lighttpd ]
then
	"${MKDIR}" -p ${HOME}/logs/configure_lighttpd
fi

log_file="lighttpd_out_$(${DATE} | ${SED} 's/ //g')"
err_file="lighttpd_err_$(${DATE} | ${SED} 's/ //g')"

"${ECHO}" "Log file is at: ${HOME}/logs/configure_lighttpd/${log_file}"
"${ECHO}" "Error file is at: ${HOME}/logs/configure_lighttpd/${err_file}"

exec 1>>${HOME}/logs/configure_lighttpd/${log_file}
exec 2>>${HOME}/logs/configure_lighttpd/${err_file}

HOME="$(cat /home/homedir.dat)"
[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
	"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
	exit 0
fi

PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"
WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
VPC_IP_RANGE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'VPCIPRANGE')"
BUILD_MACHINE_IP="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDMACHINEIP')"
AUTHENTICATOR_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHENTICATORTYPE')"
NO_REVERSE_PROXIES="$(${HOME}/utilities/config/ExtractConfigValue.sh 'NOREVERSEPROXIES')"
NO_AUTHENTICATORS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'NOAUTHENTICATORS')"
AUTH_SERVER_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHSERVERURL')"
port="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PHP" "stripped" | ${AWK} -F'|' '{print $2}' | "${SED}" '/^$/d' | "${SED}" 's/ //g')"

if [ -f /etc/php/${PHP_VERSION}/fpm/php.ini ]
then
	"${SED}" -i "/cgi.fix_pathinfo/c\ cgi.fix_pathinfo=1" /etc/php/${PHP_VERSION}/fpm/php.ini
fi

if [ -f /etc/lighttpd/lighttpd.conf ]
then
	"${RM}" /etc/lighttpd/lighttpd.conf
fi

if [ -f /var/www/html/index.lighttpd.html ]
then
	"${RM}" /var/www/html/index.lighttpd.html
fi

if [ ! -d /var/cache/lighttpd/uploads ]
then
	"${MKDIR}" -p /var/cache/lighttpd/uploads
	"${CHOWN}" -R www-data:www-data /var/cache/lighttpd
fi

if [ ! -d /var/cache/lighttpd/compress ]
then
	"${MKDIR}" -p /var/cache/lighttpd/compress
	"${CHOWN}" www-data:www-data /var/cache/lighttpd/compress
fi

"${SED}" -i "s/XXXXPHPVERSIONXXXX/${PHP_VERSION}/" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
"${SED}" -i "s/XXXXPORTXXXX/${port}/" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
"${SED}" -i "s/XXXXWEBSITEURLXXXX/${WEBSITE_URL}/g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
"${SED}" -i "s,XXXXHOMEXXXX,${HOME},g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
vpc="$(${ECHO} ${VPC_IP_RANGE} | ${CUT} -d. -f-3)\\."
"${SED}" -i "s;XXXXVPC_IP_RANGEXXXX;${vpc};g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
"${SED}" -i "s/XXXXBUILD_MACHINE_IPXXXX/${BUILD_MACHINE_IP}/g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf

if [ "${NO_AUTHENTICATORS}" != "0" ] && [ "${AUTHENTICATOR_TYPE}" = "basic-auth" ] && [ "${NO_REVERSE_PROXIES}" != "0" ]
then
	"${SED}" -i "s/#XXXXBASIC-AUTHXXXX//g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
	"${SED}" -i "s/XXXXAUTHSERVERURLXXXX/${AUTH_SERVER_URL}/g" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
	"${TOUCH}" /etc/lighttpd/.htpasswd
else
	"${SED}" -i "/#XXXXBASIC-AUTHXXXX/d" ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
fi

if [ "${NO_AUTHENTICATORS}" != "0" ] && [ "${AUTHENTICATOR_TYPE}" = "whitelist" ] && [ "${NO_REVERSE_PROXIES}" != "0" ]
then
	if [ ! -d /var/www/html ]
	then
		"${MKDIR}" -p /var/www/html
	fi
	"${ECHO}" "ErrorDocument 403 'Please visit https://"${AUTH_SERVER_URL}" to gain access'" > /var/www/html/status-403.html
	"${CHOWN}" -R www-data:www-data /var/www/html
	"${CHMOD}" 755 /var/www/html
	"${CHMOD}" 644 /var/www/html/status-403.html
	"${SED}" -i 's/#XXXXWHITE-LISTXXXX//g' ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
	# /bin/sed -i -e "/#XXXXWHITE-LISTXXXX/{r ${HOME}/webserver/configuration/reverseproxy/whitelist/allowed-ips.tmpl" -e 'd}' ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
	"${CP}" ${HOME}/webserver/configuration/reverseproxy/lighttpd/allowed-ips.tmpl ${HOME}/runtime/authenticator/webserver_ip_whitelist.dat
	"${SED}" -i "s;XXXXIP_ADDRESSESXXXX;${vpc}|127.0.0.1;g" ${HOME}/runtime/authenticator/webserver_ip_whitelist.dat
fi

if [ -f ${HOME}/webserver/configuration/reverseproxy/lighttpd/mimetypes.conf ]
then
	"${CP}" ${HOME}/webserver/configuration/reverseproxy/lighttpd/mimetypes.conf /etc/lighttpd/mimetypes.conf
fi

"${SED}" -i '/#XXXX.*/d' ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf
"${CAT}" -s ${HOME}/webserver/configuration/reverseproxy/lighttpd/lighttpd.conf > /etc/lighttpd/lighttpd.conf
"${CHOWN}" root:root /etc/lighttpd/lighttpd.conf
"${CHMOD}" 600 /etc/lighttpd/lighttpd.conf
"${ECHO}" "/etc/lighttpd/lighttpd.conf" > ${HOME}/runtime/WEBSERVER_CONFIG_LOCATION.dat

config_settings="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD:settings" "stripped" | ${SED} 's/|.*//g')"
for setting in ${config_settings}
do
	setting_name="$(${ECHO} ${setting} | ${AWK} -F'=' '{print $1}')"
	"${FIND}" /etc/lighttpd -name '*' -type f -exec sed -i "s#.*${setting_name}.*#${setting}#" {} +
done

if [ ! -d /var/cache/lighttpd/uploads ]
then
	"${MKDIR}" -p /var/cache/lighttpd/uploads
	"${CHOWN}" -R www-data:www-data /var/cache/lighttpd
fi

${HOME}/services/email/SendEmail.sh "THE LIGHTTPD REVERSE PROXY HAS BEEN INSTALLED" "Lighttpd reverse proxy is installed and primed" "INFO"
