#!/bin/sh
# certbot's deploy hook for ernest-httpd, installed as
# /etc/letsencrypt/renewal-hooks/deploy/ernest-httpd.sh (docs/design/site.md
# *The deployment*). certbot runs it once the certificate is issued or renewed: it
# copies the certificate's chain and its key into the node's directory,
# /home/httpd/ernest-httpd/node, owned by the server's user, httpd, and the
# key readable by that user alone, since certbot's own are root's. Each file
# is read as root, on standard input, and written as httpd, into a new file
# of mode 0600, 0644 for the chain, and the two are renamed over the old pair
# once both are written, so that nothing is written in the directory but what
# httpd may write there itself.
# The server's listeners serve the new pair from the next handshake on, with no
# restart, since each handshake reads the two files (report Appendix E.18). It does
# nothing else, and exits with an error where a file cannot be written.
set -eu

live=/etc/letsencrypt/live/ernest-lang.org
node=/home/httpd/ernest-httpd/node

# The file $1 written as httpd's $node/$2.new, of mode $3.
written() {
    /usr/sbin/runuser -u httpd -- /bin/sh -c 'umask 077 && cat > "$1.new" &&
        chmod "$2" "$1.new"' written "$node/$2" "$3" < "$1"
}

# Both are written before either takes its place, so that a file that cannot
# be read or written leaves the old pair, and never a chain beside another
# certificate's key.
written "$live/fullchain.pem" fullchain.pem 0644
written "$live/privkey.pem" privkey.pem 0600
/usr/sbin/runuser -u httpd -- /bin/sh -c 'mv -f "$1/privkey.pem.new" "$1/privkey.pem" &&
    mv -f "$1/fullchain.pem.new" "$1/fullchain.pem"' renamed "$node"
