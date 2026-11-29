FROM barichello/godot-ci:4.3
WORKDIR /srv
COPY . .
ENV GUNBOY_PORT=2456
EXPOSE 2456/udp
CMD ["godot", "--headless", "--path", ".", "--verbose"]
