#!/usr/bin/env bash
#SBATCH --job-name=rsyncPDB
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=8G
#SBATCH --time=1-00:00:00
#SBATCH --output=rsyncPDB.log.txt
#
# Submit via:
#   sbatch rsyncPDB.sbatch
#
# Adapted rsyncPDB.sh from: 
#   https://www.rcsb.org/docs/programmatic-access/file-download-services#automated-download-of-data
#   https://files.wwpdb.org/pub/pdb/software/rsyncPDB.sh

############################################################################
#
# Script for mirroring PDB FTP archive using rsync
#
############################################################################

# This script is being provided to PDB users as a template for using rsync 
# to mirror the FTP archive from an anonymous rsync server. You may want 
# to review rsync documentation for options that better suit your needs.
#
# Author: Thomas Solomon
# Date:   November 1, 2002

# Last Updated on: May 14, 2014

# Comment out the following line if you no longer want to see this info
#echo "Prior to first use, you must edit this script to choose a server name, port number, and rsync option!"

############################################################################
# You should CHANGE THE NEXT THREE LINES to suit your local setup
############################################################################

MIRRORDIR=/cluster/scratch/$USER/rsyncPDB  # your top level rsync directory
RSYNC=rsync                                # location of local rsync

##########################################################################################
#
#        YOU MUST UNCOMMENT YOUR CHOICE OF SERVER AND CORRESPONDING PORT BELOW
#
SERVER=rsync.ebi.ac.uk::pub/databases/pdb                     # PDBe server name
PORT=873                                                      # port PDBe server is using
export RSYNC_PROXY=proxy.service.consul:3128                  # compute nodes reach the internet only via the ETH proxy

#SERVER=rsync.wwpdb.org::ftp                                   # RCSB PDB server name
#PORT=33444                                                    # port RCSB PDB server is using
#
#SERVER=rsync.ebi.ac.uk::pub/databases/pdb                     # PDBe server name
#PORT=873                                                      # port PDBe server is using
#
#SERVER=pdb.protein.osaka-u.ac.jp::ftp                         # PDBj server name
#PORT=873                                                      # port PDBj server is using
#
##########################################################################################


############################################################################
#                                                                          #
#                                                                          #
#     YOU MUST UNCOMMENT THE RYSNC OPTION BELOW THAT MEETS YOUR NEEDS!     #
#                                                                          #
#                                                                          #
############################################################################

# Mirror one subdirectory of the archive to the same path under $MIRRORDIR, e.g.: mirror doc
mirror() {
  echo "$(date '+%F %T') mirroring ${SERVER}/$1/ to $MIRRORDIR/$1"
  ${RSYNC} -rlpt -z --delete --mkpath --port=$PORT --info=progress2 --no-inc-recursive --outbuf=N \
    "${SERVER}/$1/" "$MIRRORDIR/$1"
}

############################################################################
#--------------------------------------------------------------------------#
# Targets to mirror the entire/parts of the FTP Tree 
#--------------------------------------------------------------------------#
############################################################################

############################################################################
# Rsync the entire FTP archive /pub/pdb (Aproximately 250 GB)
############################################################################
#${RSYNC} -rlpt -v -z --delete --port=$PORT ${SERVER}/ $MIRRORDIR

############################################################################
# Rsync only the data directory /pub/pdb/data (Aproximately 192 GB)
############################################################################
#${RSYNC} -rlpt -v -z --delete --port=$PORT ${SERVER}/data/ $MIRRORDIR/data

############################################################################
#  Rsync only the derived data directory /pub/pdb/derived_data (Aproximately 163 MB)
############################################################################
#${RSYNC} -rlpt -z --delete --port=$PORT --info=progress2 --no-inc-recursive --outbuf=N ${SERVER}/derived_data/ $MIRRORDIR/derived_data
mirror "derived_data" || exit

############################################################################
#  Rsync only the doc directory /pub/pdb/doc (Aproximately 360 MB)
############################################################################
#${RSYNC} -rlpt -z --mkpath --delete --port=$PORT --info=progress2 --no-inc-recursive --outbuf=N ${SERVER}/doc/ $MIRRORDIR/doc
mirror "doc" || exit


############################################################################
#--------------------------------------------------------------------------#
# Targets to rsync only specific coordinate formats
#--------------------------------------------------------------------------#
############################################################################

############################################################################
# Rsync only the PDB format coordinates  /pub/pdb/data/structures/divided/pdb (Aproximately 20 GB)
############################################################################
#${RSYNC} -rlpt -v -z --delete --port=$PORT ${SERVER}/data/structures/divided/pdb/ $MIRRORDIR

############################################################################
# Rsync only the mmCIF format coordinates  /pub/pdb/data/structures/divided/mmCIF (Aproximately 24 GB)
############################################################################
#${RSYNC} -rlpt -z --delete --port=$PORT --info=progress2 --no-inc-recursive --outbuf=N ${SERVER}/data/structures/divided/mmCIF/ $MIRRORDIR/data/structures/divided/mmCIF
mirror "data/structures/divided/mmCIF" || exit

############################################################################
# Rsync only the XML format coordinates  /pub/pdb/data/structures/divided/XML (Aproximately 35 GB)
############################################################################
#${RSYNC} -rlpt -v -z --delete --port=$PORT ${SERVER}/data/structures/divided/XML/ $MIRRORDIR

############################################################################
# Rsync only the symlink to the latest weekly update /pub/pdb/data/status/latest (e.g. latest -> 20261120)
# squashPDB.sbatch names the image after it; synced last, so it only changes once the data above is complete
############################################################################
echo "$(date '+%F %T') mirroring ${SERVER}/data/status/latest to $MIRRORDIR/data/status/latest"
${RSYNC} -lt --mkpath --port=$PORT "${SERVER}/data/status/latest" "$MIRRORDIR/data/status/" || exit
