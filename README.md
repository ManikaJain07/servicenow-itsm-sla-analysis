# servicenow-itsm-sla-analysis
End to end IT Service Management (ITSM) SLA bottleneck analysis, predictive modeling, SQL root cause queries, and ServiceNow PDI automation.

ServiceNow IT Ticket & SLA Performance Analysis

Project Overview

In any company's IT support team, missing Service Level Agreement (SLA) deadlines slows down employees and creates unnecessary backlogs. In this project, I took 141,712 raw ServiceNow event logs, cleaned and grouped them down to 24,918 unique IT support tickets, and used Python, SQL, and Machine Learning to find out why 36.58% of tickets were missing their deadlines.
To see how these fixes work in a real tool, I also worked inside a ServiceNow Personal Developer Instance (PDI), where I configured automated Assignment Rules on the Incident table (incident.list) to stop tickets from sitting unassigned and built a ServiceNow Dashboard to monitor team queues and SLA compliance.

Tech Stack & Workflow

• Python (Pandas, Matplotlib, Scikit-Learn): Data cleaning, deduplication, visual analysis, and building two Logistic Regression models.
• PostgreSQL (via Docker & VS Code SQLTools): 12 operational business queries using CASE WHEN, CTEs, subqueries, and Window Functions (DENSE_RANK, ROW_NUMBER).
• ServiceNow PDI: Configured automated Assignment Rules on incident.list and created a ServiceNow Dashboard.

Key Findings

• Overall Scorecard: Out of 24,918 tickets, 15,803 (63.42%) were solved on time, while 9,115 (36.58%) missed their deadline.
• Passing tickets between teams causes major delays: Over half of all tickets (54.37%) were fixed by the very first team without any handoffs. On-time tickets had a median of 0 reassignments and 3 updates, whereas late tickets had a median of 1 reassignment (reaching up to 27 times) and 9 updates. Resolution time climbs steadily from 0.0 days (0 handoffs) to 19.9 days (10 handoffs).
• Hidden mid-sized teams and unassigned tickets are major bottlenecks: Frontline Group 70 handles 37.90% of all tickets and still meets deadlines 83.84% of the time. By contrast, tickets left unassigned (Not Available, 8.66% of volume) failed 51.37% of the time. Digging deeper in SQL across all teams with 100+ tickets uncovered severe bottlenecks in mid-sized groups: Group 12 (86.99% failed), Group 37 (75.00% failed), Group 10 (74.93% failed), and Group 66 (69.68% failed).
• Failing categories & branch-specific trouble spots: Category 45 (74.09% failed) and Category 61 (52.96% failed) had the worst failure rates—driven heavily by Subcategory 150 (96.33% failed) inside Category 45. Branch-level SQL analysis also revealed recurring local issues, such as Category 40 – Subcategory 43 failing 100% of the time at both Location 93 and Location 143, while Location 204 had the longest average wait time (9.01 days).
• Early-week congestion slows teams down: Nearly 80% of weekly tickets (19,887) arrive between Monday and Thursday (peaking on Mondays with 5,947 tickets and during the 8:00 AM – 11:00 AM rush), leading to a 37.90% failure rate compared to 33.61% on Fridays and 24.21% on weekends.

Predictive Modeling (Fixing Data Leakage)

• Day-1 Early-Warning Model (73.15% Accuracy): Trained strictly on details known the moment a ticket is created (category, subcategory, assignment_group, location, and priority), beating the 61.94% baseline by +11.21%. It catches 52% of future SLA breaches on Day 1 with 70% precision.
• Post-Resolution Driver Model (89.43% Accuracy): Includes final resolution time, total updates, and total reassignments across 23,368 resolved tickets (catching 80% of breaches), confirming how strongly workflow delays drive missed deadlines.

Files in This Repository

• ServiceNow_Incident_Data_Analysis.ipynb — Full Python notebook with data cleaning, visual charts, and both predictive models.
• itsm_sla_analysis.sql — 12 PostgreSQL queries analyzing team bottlenecks, location-specific recurring failures, and weekly workload trends.
• cleaned_tickets.csv — Deduplicated dataset (24,918 unique tickets) ready to reproduce the SQL analysis.
• ITSM_SLA_Executive_Summary.docx — Non-technical executive summary and 5-step action plan for management.
