{
  # Ensure apps with bundled runtimes find the system CA bundle
  environment.sessionVariables.SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
}
