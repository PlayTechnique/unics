FROM debian:unstable AS base

# wget to download the simh source code
# neovim to have a competent text editor

RUN apt-get update -y && apt-get upgrade -y && \
    # wget and neovim are for my convenience for downloading/editing files
    apt-get install -y --no-install-recommends wget neovim ca-certificates && \
    # deps from https://github.com/simh/simh/blob/master/README.md#linux---dependencies
    apt-get install -y --no-install-recommends make gcc libpcap-dev libvdeplug-dev libpcre2-dev libedit-dev libsdl2-dev libpng-dev libsdl2-ttf-dev && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /root/simh

RUN wget https://github.com/open-simh/simh/archive/master.tar.gz && \
    tar xf master.tar.gz  && \
    make -C simh-master vax780 && \
    cp simh-master/BIN/vax780 . && \
    rm -rf master.tar.gz simh-master


# Now that opensimh is compiled, let's get BSD 4.3 compiled
# https://gunkies.org/wiki/Installing_4.3_BSD_on_SIMH and
# https://www.tuhs.org/Archive/Distributions/UCB/4BSD/4.3BSD/
FROM debian:unstable
WORKDIR /root/simh

COPY mkdisttap.pl install.ini boot42 .
COPY --from=base /root/simh/vax780 .

# libedit2 is needed as a dependency for vax780
# libvdeplug2 is needed as a dependency for vax780
# I found out about this by running vax780 on line 50 and seeing errors
RUN apt-get update \
    && apt-get install -y --no-install-recommends wget ca-certificates libedit2 libvdeplug2 \
    && rm -rf /var/lib/apt/lists/*
# This should grab all of the 4.3BSD files. The tuhs.org folks do reorganise their
# site from time to time, so this might need upkeep
RUN wget -r -np -nH --cut-dirs=5 -R "index.html*" \
    https://www.tuhs.org/Archive/Distributions/UCB/4BSD/4.3BSD/

RUN gzip -d *.gz
RUN ls -la && echo "========="
RUN chmod +x ./mkdisttap.pl 
RUN perl ./mkdisttap.pl > 43.tap

# To reproduce the sendmail bug, we must come into the container from outside on port 25
EXPOSE 25

COPY setup.exp .
#RUN setup.exp
