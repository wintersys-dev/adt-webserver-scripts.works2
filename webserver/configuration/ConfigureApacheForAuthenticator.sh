#!/bin/sh
#: Name:        ConfigureApacheForAuthenticator.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (ConfigureApacheForAuthenticator.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ConfigureApacheForAuthenticator.sh [options]
#:              ConfigureApacheForAuthenticator.sh [-h|--help]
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

if [ ! -d ${HOME}/logs/configure_apache ]
then
	"${MKDIR}" -p ${HOME}/logs/configure_apache
fi

log_file="apache_out_$(${DATE} | ${SED} 's/ //g')"
err_file="apache_err_$(${DATE} | ${SED} 's/ //g')"

"${ECHO}" "Log file is at: ${HOME}/logs/configure_apache/${log_file}"
"${ECHO}" "Error file is at: ${HOME}/logs/configure_apache/${err_file}"

exec 1>>${HOME}/logs/configure_apache/${log_file}
exec 2>>${HOME}/logs/configure_apache/${err_file}

PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"
WEBSITE_NAME="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEDISPLAYNAME')"
WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
WEBSITE_URL="$(${ECHO} ${WEBSITE_URL} | ${SED} 's/[^.]*./auth./')"
USER_EMAIL_DOMAIN="$(${HOME}/utilities/config/ExtractConfigValue.sh 'USEREMAILDOMAIN')"
ROOT_DOMAIN="$(${ECHO} ${WEBSITE_URL} | ${AWK} -F'.' '{$1=""}1' | "${SED}" 's/^.//' | "${SED}" 's/ /\./g')"
MOD_SECURITY="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MODSECURITY')"
SERVER_USER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SERVERUSER')"
AUTHENTICATOR_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHENTICATORTYPE')"
port="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PHP" "stripped" | ${AWK} -F'|' '{print $2}' | "${SED}" '/^$/d' | "${SED}" 's/ //g')"

if [ -d /etc/apache2/sites-available ] && [ "$(${FIND} /etc/nginx/sites-available -prune -empty 2>/dev/null)" = "" ]
then
	"${RM}" /etc/apache2/sites-available/*
else
	"${MKDIR}" -p /etc/apache2/sites-available
fi

if [ -d /etc/apache2/sites-enabled ] && [ "$(${FIND} /etc/nginx/sites-enabled -prune -empty 2>/dev/null)" = "" ]
then
	"${RM}" /etc/apache2/sites-enabled/*
else
	"${MKDIR}" -p /etc/apache2/sites-enabled
fi

if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:source')" = "1" ]
then
	"${SED}" -i 's/#XXXXSOURCE_STYLE####//g' ${HOME}/webserver/configuration/authenticator/apache/apache2.conf
	"${CP}" ${HOME}/webserver/configuration/authenticator/apache/envvars.conf "${ENVVARS}"
else
	if [ "$(${HOME}/utilities/config/CheckConfigValue.sh APPLICATIONLANGUAGE:PHP)" = "1" ]
	then
		"${A2ENMOD}" php${PHP_VERSION}-fpm
		"${A2ENCONF}" php${PHP_VERSION}-fpm
	fi
	"${SED}" -i 's/#XXXXREPO_STYLE####//g' ${HOME}/webserver/configuration/authenticator/apache/apache2.conf
fi

"${CAT}" -s ${HOME}/webserver/configuration/authenticator/apache/apache2.conf > /etc/apache2/apache2.conf

"${OPENSSL}" dhparam -out /etc/ssl/certs/dhparam.pem 2048

export HOME="$(cat /home/homedir.dat)"
"${SED}" -i "s/XXXXWEBSITEURLXXXX/${WEBSITE_URL}/g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${SED}" -i "s,XXXXHOMEXXXX,${HOME},g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${SED}" -i "s/XXXXROOTDOMAINXXXX/${ROOT_DOMAIN}/g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${SED}" -i "s/XXXXWEBSITE_URLXXXXX/${WEBSERVER_URL}/g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${SED}" -i "s/XXXXPORTXXXX/${port}/" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${SED}" -i "s/XXXXPHPVERSIONXXXX/${PHP_VERSION}/" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf

if [ "${MOD_SECURITY}" = "1" ]
then
	"${SED}" -i "s/#XXXXMODSECURITYXXXX//g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
fi

if [ ! -d /var/lib/php/session ]
then
	"${MKDIR}" -p /var/lib/php/sessions
	"${CHOWN}" -R www-data:www-data /var/lib/php
fi

php_ini="/etc/php/${PHP_VERSION}/fpm/php.ini"
www_conf="/etc/php/${PHP_VERSION}/fpm/pool.d/www.conf"
"${SED}" -i "s/^;env/env/g" ${www_conf}

if [ "$(${ECHO} ${port} | ${GREP} -o "^[0-9]*$")" != "" ]
then
	"${SED}" -i "s/^listen =.*/listen = 127.0.0.1:${port}/g" ${www_conf}
	"${SED}" -i "s/^;listen.allowed_clients/listen.allowed_clients/" ${www_conf}
else
	"${SED}" -i "s,^listen =.*,listen = /var/run/php${PHP_VERSION}-fpm.sock,g" ${www_conf}
	"${SED}" -i "s/^;listen.mode/listen.mode/" ${www_conf}
fi

"${SED}" -i "s%^open_basedir =.*%open_basedir = /var/www%" ${php_ini}

if [ "$(${ECHO} ${port} | ${GREP} -o "^[0-9]*$")" != "" ]
then
	"${SED}" -i "s/#XXXXFASTCGIPORTXXXX//g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
else
	"${SED}" -i "s/#XXXXFASTCGISOCKETXXXX//g" ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
fi

"${SED}" -i '/#XXXX.*/d' ${HOME}/webserver/configuration/authenticator/apache/site-available.conf
"${CAT}" -s ${HOME}/webserver/configuration/authenticator/apache/site-available.conf > /etc/apache2/sites-available/${WEBSITE_NAME}
"${CHMOD}" 600 /etc/apache2/sites-available/${WEBSITE_NAME}
"${CHOWN}" root:root /etc/apache2/sites-available/${WEBSITE_NAME}
"${LN}" -s /etc/apache2/sites-available/${WEBSITE_NAME} /etc/apache2/sites-enabled/${WEBSITE_NAME}
"${ECHO}" "/etc/apache2/sites-available/${WEBSITE_NAME}" > ${HOME}/runtime/WEBSERVER_CONFIG_LOCATION.dat

config_settings="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE:settings" "stripped" | ${SED} 's/|.*//g')"
for setting in ${config_settings}
do
	setting_name="$(${ECHO} ${setting} | ${AWK} -F'=' '{print $1}')"
	setting_value="$(${ECHO} ${setting} | ${AWK} -F'=' '{print $2}')"
	"${FIND}" /etc/apache2 -name '*' -type f -exec sed -i "s/^${setting_name}.*/${setting_name} ${setting_value}/" {} +
done

"${CHOWN}" -R www-data:www-data /etc/apache2

for conf_file in /etc/apache2/conf-enabled/sec*
do
	if [ -f "${conf_file}" ]
	then
		"${UNLINK}" ${conf_file}
		break
	fi
done

if [ ! -d /var/www/html ]
then
	"${MKDIR}" -p /var/www/html
	"${CHMOD}" 755 /var/www/html
	"${CHOWN}" www-data:www-data /var/www/html
fi

if [ "${AUTHENTICATOR_TYPE}" = "firewall" ] || [ "${AUTHENTICATOR_TYPE}" = "whitelist" ]
then
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/index.html /var/www/html/index.html
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/submit.php /var/www/html/submit.php
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/submit1.php /var/www/html/submit1.php
	"${CHOWN}" www-data:www-data /var/www/html/*
	"${CHMOD}" 644 /var/www/html/*
	"${SED}" -i "s/XXXXUSEREMAILDOMAINXXXX/${USER_EMAIL_DOMAIN}/g" /var/www/html/index.html
	"${SED}" -i "s/XXXXWEBSITEURLXXXX/${WEBSITE_URL}/g" /var/www/html/index.html
	if [ ! -d /var/www/${AUTHENTICATOR_TYPE} ]
	then
		"${MKDIR}" /var/www/${AUTHENTICATOR_TYPE}
		"${CHOWN}" www-data:www-data /var/www/${AUTHENTICATOR_TYPE}
	fi
elif [ "${AUTHENTICATOR_TYPE}" = "basic-auth" ]
then
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/index.html /var/www/html/index.html
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/submit.php /var/www/html/submit.php
	"${CHOWN}" www-data:www-data /var/www/html/*
	"${CHMOD}" 644 /var/www/html/*
	"${SED}" -i "s/XXXXUSEREMAILDOMAINXXXX/${USER_EMAIL_DOMAIN}/g" /var/www/html/index.html
	if [ ! -d /var/www/${AUTHENTICATOR_TYPE} ]
	then
		"${MKDIR}" /var/www/${AUTHENTICATOR_TYPE}
		"${CHOWN}" www-data:www-data /var/www/${AUTHENTICATOR_TYPE}
	fi
elif [ "${AUTHENTICATOR_TYPE}" = "wire-guard" ]
then
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/index.html /var/www/html/index.html
	"${CP}" ${HOME}/webserver/configuration/authenticator/${AUTHENTICATOR_TYPE}/submit.php /var/www/html/submit.php
	"${CHOWN}" www-data:www-data /var/www/html/*
	"${CHMOD}" 644 /var/www/html/*
	"${SED}" -i "s/XXXXUSEREMAILDOMAINXXXX/${USER_EMAIL_DOMAIN}/g" /var/www/html/index.html
	"${SED}" -i "s/XXXXWEBSITEURLXXXX/${WEBSITE_URL}/g" /var/www/html/index.html
	reverseproxy_ips="$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "reverseproxyips/*")"
	"${SED}" -i "s/XXXXREVERSE_PROXY_IPSXXXX/${reverseproxy_ips}/g" /var/www/html/index.html

	if [ ! -d /var/www/${AUTHENTICATOR_TYPE} ]
	then
		"${MKDIR}" /var/www/${AUTHENTICATOR_TYPE}
		"${CHOWN}" www-data:www-data /var/www/${AUTHENTICATOR_TYPE}
	fi
fi

"${SED}" '/#XXXX.*/d' /etc/apache2/sites-available/${WEBSITE_NAME}

${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm stop
${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm start
${HOME}/utilities/processing/RunServiceCommand.sh apache2 stop
${HOME}/utilities/processing/RunServiceCommand.sh apache2 start

#${HOME}/services/dns/TrustRemoteProxy.sh
${HOME}/services/email/SendEmail.sh "THE APACHE WEBSERVER HAS BEEN INSTALLED" "Apache webserver built from repositories is installed and primed" "INFO"
