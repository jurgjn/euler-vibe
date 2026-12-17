# Sandboxing local/Desktop AI apps with docker

**Download & create a VM** called "claude-webtop" (runs an isolated linux virtual machine accessible via a web browser):

```
docker run -d \
    --name claude-webtop --shm-size=1gb \
    -v claude-webtop-config:/config \
    -e PUID=1000 -e PGID=1000 \
    -p 127.0.0.1:3000:3000 \
    lscr.io/linuxserver/webtop:latest
```

**Open [http://localhost:3000](http://localhost:3000) on your computer.** This opens a separate linux Desktop in a browser window Install the AI app (e.g. claude, chatgpt etc) in the terminal, e.g. `proot-apps install claude` or `proot-apps install chatpt`, log in using verification code..

**Stop the machine** (state, e.g. installed apps are preserved on the `claude-webtop-config` volume)
```
docker stop claude-webtop
```

Then can start again with:
```
docker start claude-webtop
```

Uninstall:
```
docker rm -f claude-webtop
docker volume rm claude-webtop-config
```
