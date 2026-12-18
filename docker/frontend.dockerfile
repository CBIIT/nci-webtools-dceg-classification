# The minimal image uses microdnf, which does not need the system Python 3.9
# that the full image's dnf depends on; httpd needs no Python at all.
FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal

RUN microdnf -y upgrade \
    && microdnf -y install --setopt=install_weak_deps=0 httpd \
    && microdnf clean all

# Fail the build if anything pulled the system Python 3.9 back in
RUN test ! -e /usr/bin/python3.9

COPY docker/frontend.conf /etc/httpd/conf.d/frontend.conf

WORKDIR /var/www/html

COPY client .

RUN chown -R apache:apache .

EXPOSE 80

ENV TIMEOUT=900

CMD rm -rf /run/httpd/* /tmp/httpd* \
    && exec /usr/sbin/httpd -DFOREGROUND