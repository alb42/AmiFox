/* Send url to AmiFox */
ADDRESS AMIFOX.1
OPTIONS RESULTS

GETSTATUS
say "current status:" RESULT

URL "https://blog.alb42.de/programs/amifox"
SHOW
TOFRONT

GETSTATUS
say "current status:" RESULT

