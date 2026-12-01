{{- define "apache-conf" }}
ServerTokens Prod
{{- if not .Values.conf.fake_shib }}
<Location /Shibboleth.sso>
    SetHandler shib-handler
    Satisfy Any
</Location>

<IfModule mod_shib>
    <Location /login >
        SetHandler None
        AuthType shibboleth
        ShibRequireSession On
        require valid-user
    </Location>
    {{- if .Values.apache.link_force_authn }}
    # Linking an OpenID Connect login to an existing account must not
    # ride on a Shibboleth session somebody else left in the browser.
    <Location /login/link >
        ShibRequestSetting forceAuthn true
    </Location>
    {{- end }}
    # Start the Shibboleth login for linking at the discovery service of
    # the federation that brokered the user's OpenID Connect login.
    {{- range $federation, $initiator := .Values.apache.link_session_initiators }}
    <Location /login/link/{{ $federation }} >
        ShibRequestSetting requireSessionWith {{ $initiator }}
    </Location>
    {{- end }}
</IfModule>
{{- end }}

<VirtualHost *:80>
  {{- if .Values.apache.servername }}
  ServerName {{ .Values.apache.servername }}
  {{- end }}

  DocumentRoot "/var/lib/manuka/"

  WSGIDaemonProcess manuka python-path=/usr/local/lib/python3.10/site-packages processes=1 threads=2 user=www-data group=www-data display-name=%{GROUP}
  WSGIProcessGroup manuka
  WSGIScriptAlias / /var/lib/manuka/wsgi.py
  WSGIApplicationGroup %{GLOBAL}
  ErrorLogFormat "%{cu}t %M"
  ErrorLog /dev/stdout

  <Directory /var/lib/manuka>
    Options -Indexes +FollowSymLinks +MultiViews
    AllowOverride None
    Require all granted
  </Directory>

  Alias /robots.txt "/var/lib/manuka/robots.txt"

  CustomLog /dev/stdout combined
  ErrorLog /dev/stdout

  ServerSignature Off
  SetEnvIf X-Forwarded-Proto https HTTPS=1

</VirtualHost>
{{- end }}
