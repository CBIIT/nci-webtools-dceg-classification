# The minimal image uses microdnf, which does not need the system Python 3.9
# that the full image's dnf depends on, so the image ships Python 3.13 only.
FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal

# install dependencies; the urw-base35 fonts are what plot.R's Helvetica and
# Courier text resolve to (weak deps on the full image, skipped here)
RUN microdnf -y upgrade \
    && microdnf -y install --setopt=install_weak_deps=0 \
    java \
    python3.13 \
    python3.13-devel \
    python3.13-pip \
    R \
    urw-base35-nimbus-mono-ps-fonts \
    urw-base35-nimbus-sans-fonts \
    && microdnf clean all

ENV APP_HOME=/server

ENV PYTHONPATH=${APP_HOME}:${PYTHONPATH}

ENV PYTHONUNBUFFERED=1

ENV PORT=9000

ENV TIMEOUT=900

RUN mkdir -p ${APP_HOME}

WORKDIR ${APP_HOME}

COPY server/requirements.txt .

RUN python3.13 -m pip install --no-cache-dir --upgrade --ignore-installed pip \
    && python3.13 -m pip install --no-cache-dir -r requirements.txt \
    && python3.13 -m pip uninstall -y pip \
    && microdnf -y remove python3.13-pip \
    && microdnf clean all

# Fail the build if anything pulled the system Python 3.9 back in
RUN test ! -e /usr/bin/python3.9

COPY server/ .

EXPOSE ${PORT}

CMD gunicorn \
    server:app \
    --workers `nproc` \
    --worker-class uvicorn_worker.UvicornWorker \
    --bind 0.0.0.0:${PORT} \
    --enable-stdio-inheritance \
    --capture-output
