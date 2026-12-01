FROM nginxinc/nginx-unprivileged:alpine

USER root

RUN apk upgrade --no-cache

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY build/ /usr/share/nginx/html/

USER 101

EXPOSE 8080
