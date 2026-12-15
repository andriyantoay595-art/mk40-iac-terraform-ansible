FROM golang:1.26-alpine AS build
WORKDIR /src
COPY go.mod main.go ./
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /helpdesk .

FROM alpine:3.22
COPY --from=build /helpdesk /usr/local/bin/helpdesk
USER 65534
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/helpdesk"]
