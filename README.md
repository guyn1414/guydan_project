Names: Guy and Dan 
Repository: https://github.com/guyn1414/guydan_project

What we collect and why

Every 30 minutes we save a sample from 4 sources about London: how many bikes are available at two TfL bike stations, the status of the tube lines, the weather, and the status of the main roads.

We want to check if tube disruptions affect the number of bikes at the stations, after taking weather, traffic and time of day into account. None of these sources keep their old values, so if we don't save a sample it's gone.

More details about the sources are in SOURCE.md.

Schema

Each sample is one JSON file in raw/YYYY-mm-dd/HHMM.json (UTC time) with 4 keys: bikes, tube, weather and roads.

Later we will turn all the samples into data/dataset.csv with one row per station per sample. The columns are explained in SOURCE.md.

How to run

You need bash, curl and jq.

To take one sample, run from the project folder:

bin/collect.sh

On the course server it runs every 30 minutes with cron:

*/30 * * * * /home/guy.naor/guydan_project/bin/collect.sh >> /home/guy.naor/guydan_project/collect.log 2>&1
Findings

No findings yet. We started collecting on the course server on 2026-12-05.

What broke and how we handled it

2026-12-05 - rsync to the server didn't work. We got "Permission denied" three times. Looking at the error we saw it tried to log in as "USER", because we copied the command from the instructions and forgot to put our username instead of USER. We ran it again with guy.naor and it worked. There was nothing wrong with the server or the password, only the username.

2026-12-05 - problems with crontab in nano. At first the ctrl shortcuts in nano didn't seem to work, and after pasting, the cron line looked like it was missing the end (2>& instead of 2>&1). We checked with crontab -l and made sure the whole line was saved and ends with 2>&1. If the line is broken cron can't run the script and we lose samples.

What we would do differently

We'll fill this in at the end of the semester.
