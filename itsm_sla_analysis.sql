CREATE TABLE cleaned_tickets (
    number VARCHAR(20),
    incident_state VARCHAR(50),
    active BOOLEAN,
    reassignment_count INT,
    reopen_count INT,
    sys_mod_count INT,
    made_sla BOOLEAN,
    caller_id VARCHAR(50),
    opened_by VARCHAR(50),
    opened_at TIMESTAMP,
    sys_updated_by VARCHAR(50),
    contact_type VARCHAR(50),
    location VARCHAR(50),
    category VARCHAR(50),
    subcategory VARCHAR(50),
    u_symptom VARCHAR(50),
    impact VARCHAR(30),
    urgency VARCHAR(30),
    priority VARCHAR(30),
    assignment_group VARCHAR(50),
    assigned_to VARCHAR(50),
    knowledge BOOLEAN,
    u_priority_confirmation BOOLEAN,
    notify VARCHAR(30),
    problem_id VARCHAR(50),
    closed_code VARCHAR(30),
    resolved_by VARCHAR(50),
    resolved_at TIMESTAMP,
    closed_at TIMESTAMP,
    days_taken NUMERIC(10, 4)
);

COPY cleaned_tickets
FROM '/tmp/cleaned_tickets.csv'
DELIMITER ','
CSV HEADER;

SELECT COUNT(*) AS total_tickets FROM cleaned_tickets; --total tickets

--Question 1: Out of all 24,918 tickets, how many met their deadline (True), how many missed it (False), and what is the exact overall failure percentage and met percentage?
SELECT SUM(CASE WHEN made_sla = TRUE
THEN 1
ELSE 0
END) AS sla_met,

SUM(CASE WHEN made_sla = FALSE
THEN 1
ELSE 0
END) AS sla_breached,

ROUND((100.0*SUM(CASE WHEN made_sla = FALSE
THEN 1
ELSE 0 END))/ COUNT(*),2) AS failure_percentage,

ROUND((100.0*SUM(CASE WHEN made_sla = TRUE
THEN 1
ELSE 0 END))/ COUNT(*),2) AS met_percentage FROM cleaned_tickets;


--Question 2: Earlier in Python, we noticed about 1,550 tickets had no resolved_at timestamp. Did those "missing time" tickets fail their deadlines way more often than normal resolved tickets?
SELECT ROUND((100.0*SUM(CASE WHEN resolved_at IS NULL AND made_sla = TRUE
THEN 1
ELSE 0
END))/(SUM(CASE WHEN resolved_at IS NULL THEN 1 ELSE 0 END)),2) AS no_timestamp_tickets_met,

ROUND((100.0*SUM(CASE WHEN resolved_at IS NULL AND made_sla = FALSE
THEN 1
ELSE 0
END))/(SUM(CASE WHEN resolved_at IS NULL THEN 1 ELSE 0 END)),2) AS no_timestamp_tickets_breached,

ROUND((100.0*SUM(CASE WHEN resolved_at IS NOT NULL AND made_sla = TRUE
THEN 1
ELSE 0
END))/(SUM(CASE WHEN resolved_at IS NOT NULL THEN 1 ELSE 0 END)),2) AS timestamp_tickets_met, 

ROUND((100.0*SUM(CASE WHEN resolved_at IS NOT NULL AND made_sla =   False
THEN 1
ELSE 0
END))/(SUM(CASE WHEN resolved_at IS NOT NULL THEN 1 ELSE 0 END)),2) AS timestamp_tickets_breached FROM cleaned_tickets;


-- Question 3: When an issue is marked 1 - Critical or 2 - High, it gets a much shorter deadline. Do support teams struggle to meet those tight deadlines compared to normal 3 - Moderate tickets?
SELECT priority, ROUND(100.0*(SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END))/(SUM(CASE WHEN made_sla IS NOT NULL THEN 1 ELSE 0 END )),2) AS percentage_of_tickets_met,
ROUND(100.0*(SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END))/(SUM(CASE WHEN made_sla IS NOT NULL THEN 1 ELSE 0 END )),2) AS percentage_of_tickets_breached FROM cleaned_tickets
GROUP BY priority
ORDER BY priority ASC;

--Question 4: At how many team handoffs do tickets start failing?
SELECT CASE WHEN reassignment_count = 0 THEN '0 Handoffs'
WHEN reassignment_count = 1 THEN '1 Handoff'
WHEN reassignment_count = 2 THEN '2 Handoffs'
ELSE '3 or More Handoffs'
END AS handoff_group,

COUNT(*) AS total_tickets,

ROUND(AVG(days_taken), 2) AS average_days,

ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS failure_percentage FROM cleaned_tickets
GROUP BY CASE WHEN reassignment_count = 0 THEN '0 Handoffs'
WHEN reassignment_count = 1 THEN '1 Handoff'
WHEN reassignment_count = 2 THEN '2 Handoffs'
ELSE '3 or More Handoffs'END
ORDER BY MIN(reassignment_count);

--Question 5: Compare tickets that have no team assigned (Not Available) against tickets assigned to a real team. How often do unassigned tickets miss their deadlines, and how many extra updates do they take?
SELECT CASE WHEN assignment_group IS NULL OR assignment_group = 'Not Available' THEN 'Unassigned' ELSE 'Assigned' END AS team_status,

COUNT(*) AS total_tickets,

ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS failure_percentage,

ROUND(100.0 * SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END) / COUNT(*), 2) AS met_percentage,

ROUND(AVG(sys_mod_count), 2) AS average_updates
FROM cleaned_tickets
GROUP BY
CASE WHEN assignment_group IS NULL OR assignment_group = 'Not Available' THEN 'Unassigned' ELSE 'Assigned' END;


-- Question 6: Which busy support teams have the worst failure rates?
SELECT assignment_group,
COUNT(*) AS total_tickets,
SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) AS failed_tickets,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*),2) AS failure_percentage
FROM cleaned_tickets
GROUP BY assignment_group
HAVING COUNT(*) >= 100
ORDER BY failure_percentage DESC;

-- Question 7: We already know Category 45 and Category 46 are big trouble spots. Looking inside just those two categories and finding which specific subcategories (with at least 20 tickets) are causing the most missed deadlines.
SELECT category, subcategory,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS failure_percentage,
ROUND(100.0 * SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END) / COUNT(*), 2) AS met_percentage 
FROM cleaned_tickets
WHERE category = 'Category 45' OR category = 'Category 61'
GROUP BY category, subcategory
HAVING COUNT(*) >= 20
ORDER BY category DESC;

-- Question 8: Looking at our top 6 busiest office locations (Location 204, 161, 143, 108, 93, 51) and checking which office has the highest rate of missed deadlines and longest wait times.
SELECT location,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS failure_percentage,
ROUND(100.0 * SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END) / COUNT(*), 2) AS met_percentage,
ROUND(AVG(days_taken), 2) AS average_wait_days FROM cleaned_tickets
WHERE location IN ('Location 204', 'Location 161', 'Location 143', 'Location 108', 'Location 93', 'Location 51')
GROUP BY location
ORDER BY failure_percentage DESC;

-- Question 9: Comparing tickets where a troubleshooting guide was used (knowledge = True) against tickets where no guide was used (knowledge = False). Do guides actually lower failure rates and speed up fixes?
SELECT knowledge, COUNT(*) AS total_tickets,
SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) AS failed_tickets,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS failure_percentage,
ROUND(100.0 * SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END) / COUNT(*),2) AS met_percentage,
ROUND(AVG(days_taken), 2) AS average_resolution_days
FROM cleaned_tickets
WHERE knowledge IN (TRUE, FALSE)
GROUP BY knowledge
ORDER BY knowledge DESC;

-- Question 10: For our 5 busiest support teams, pull out the 3 worst delayed tickets in each team and comparing them against that team's normal average resolution time.
WITH busiest_teams AS (
SELECT assignment_group
FROM cleaned_tickets
GROUP BY assignment_group
ORDER BY COUNT(*) DESC
LIMIT 5),

ranked_tickets AS (
SELECT
ct.*,
ROW_NUMBER() OVER (PARTITION BY ct.assignment_group ORDER BY ct.days_taken DESC) AS delay_rank,

AVG(ct.days_taken) OVER (PARTITION BY ct.assignment_group) AS team_avg_days

FROM cleaned_tickets ct
JOIN busiest_teams bt
ON ct.assignment_group = bt.assignment_group
WHERE ct.days_taken IS NOT NULL)

SELECT *,
ROUND(team_avg_days::numeric, 2) AS team_average_days,
ROUND((days_taken - team_avg_days)::numeric, 2) AS days_above_average
FROM ranked_tickets
WHERE delay_rank <= 3
ORDER BY assignment_group, delay_rank;

-- Question 11: Which day of the week (Monday–Sunday) or hour of the day receives the highest number of tickets, and do tickets opened on Fridays or weekends breach their SLAs more often?
SELECT
TO_CHAR(opened_at, 'Day') AS day_of_week,
COUNT(*) AS total_tickets
FROM cleaned_tickets
GROUP BY TO_CHAR(opened_at, 'Day')
ORDER BY total_tickets DESC;

SELECT
EXTRACT(HOUR FROM opened_at) AS opening_hour,
COUNT(*) AS total_tickets
FROM cleaned_tickets
GROUP BY EXTRACT(HOUR FROM opened_at)
ORDER BY total_tickets DESC;

SELECT
CASE
WHEN EXTRACT(ISODOW FROM opened_at) = 5 THEN 'Friday'
WHEN EXTRACT(ISODOW FROM opened_at) IN (6, 7) THEN 'Weekend'
ELSE 'Monday-Thursday'
END AS day_group,

COUNT(*) AS total_tickets,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*),2) AS failure_percentage,
ROUND(100.0 * SUM(CASE WHEN made_sla = TRUE THEN 1 ELSE 0 END) / COUNT(*),2) AS met_percentage

FROM cleaned_tickets
WHERE opened_at IS NOT NULL
GROUP BY day_group
ORDER BY failure_percentage DESC;

-- Question 12: Finding recurring problems causing SLA breaches across our top 6 busiest office locations.
SELECT location, category, subcategory,
COUNT(*) AS total_tickets,
SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) AS failed_tickets,
ROUND(100.0 * SUM(CASE WHEN made_sla = FALSE THEN 1 ELSE 0 END) / COUNT(*),2) AS failure_percentage

FROM cleaned_tickets
WHERE location IN ('Location 204', 'Location 161', 'Location 143', 'Location 108', 'Location 93', 'Location 51')
GROUP BY location, category, subcategory
HAVING COUNT(*) >= 20
ORDER BY location DESC, failed_tickets DESC;







