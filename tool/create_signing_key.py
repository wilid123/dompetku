"""One-time local setup for Dompetku Android releases."""
import getpass
import os
from pathlib import Path
import subprocess
import tempfile


def create_key(target, password):
    if target.exists():
        raise SystemExit("File sudah ada. Gunakan kunci yang sama untuk setiap rilis.")
    with tempfile.TemporaryDirectory() as folder:
        cert = str(Path(folder) / "cert.pem")
        config = Path(folder) / "openssl.cnf"
        config.write_text("[req]\ndistinguished_name=dn\n[dn]\n", encoding="ascii")
        key = subprocess.check_output([
            "openssl", "req", "-config", str(config), "-newkey", "rsa:3072", "-nodes", "-keyout", "-",
            "-x509", "-sha256", "-days", "12000", "-subj", "/CN=Dompetku", "-out", cert,
        ])
        bundle = subprocess.check_output([
            "openssl", "pkcs12", "-export",
            "-name", "dompetku", "-passout", "env:STORE_PASS",
            "-keypbe", "AES-256-CBC", "-certpbe", "AES-256-CBC",
        ], input=key + Path(cert).read_bytes(), env=dict(os.environ, STORE_PASS=password))
    with target.open("xb") as output:
        output.write(bundle)


if __name__ == "__main__":
    password = getpass.getpass("Password baru (minimal 16 karakter ASCII): ")
    if len(password) < 16 or not password.isascii() or password != getpass.getpass("Ulangi password: "):
        raise SystemExit("Password tidak sesuai.")
    target = Path.home() / "dompetku.p12"
    create_key(target, password)
    print("Simpan cadangan kunci di tempat aman:", target)
