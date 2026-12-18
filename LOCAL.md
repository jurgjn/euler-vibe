# Sandboxing local/Desktop AI apps with Docker

Desktop AI apps (e.g. Claude or ChatGPT) typically come with a built-in sandbox of some kind that limits what they can do on your computer. However, these apps change all the time, and the rules of the built-in sandbox are not always clear. One solution is to run the AI app in an isolated virtual machine (VM). The app then sees only the VM and the folder(s) you choose to share with it.

The only requirement is Docker, which you can install from the ETH Self-Service app. The VM still has full network access, so the AI app could upload any data that you give it such as the files in the shared folder. **No guarantees, use at your own risk!**

**Create the VM**, called `VM_FOR_AI`. The VM is an isolated Linux desktop that you use through a web browser. It keeps its installed apps and settings on its own disk, `VM_FOR_AI_DISK`. The only folder on your computer that the VM can see is `SHARED_WITH_AI` in your home folder. This step only creates the VM; it does not start it:

```
mkdir -p "$HOME/SHARED_WITH_AI"
docker create \
    --name VM_FOR_AI --shm-size=1gb \
    -v VM_FOR_AI_DISK:/config \
    -v "$HOME/SHARED_WITH_AI":/config/SHARED_WITH_AI \
    -e PUID=1000 -e PGID=1000 \
    -p 127.0.0.1:3000:3000 \
    lscr.io/linuxserver/webtop:latest
```

**Start the VM:**
```
docker start VM_FOR_AI
```

**Open [http://localhost:3000](http://localhost:3000) in your web browser.** The browser window shows the desktop of the VM. Open a terminal on this desktop and install the AI app, for example with `proot-apps install claude` or `proot-apps install chatgpt`. Then log in to the app with a verification code.

**Stop the VM.** The VM keeps its installed apps and settings:
```
docker stop VM_FOR_AI
```

Start the VM again with `docker start VM_FOR_AI`.

**Uninstall the VM.** This deletes the VM and its disk, including the installed apps and settings. The folder `SHARED_WITH_AI` on your computer is kept:
```
docker rm -f VM_FOR_AI
docker volume rm VM_FOR_AI_DISK
```
