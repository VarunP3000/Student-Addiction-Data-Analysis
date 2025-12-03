USE SocialMediaRelationships
GO

--Table Creation
DROP TABLE IF EXISTS AddictionAssessment;
DROP TABLE IF EXISTS Relationships;
DROP TABLE IF EXISTS MentalHealth;
DROP TABLE IF EXISTS Sleep;
DROP TABLE IF EXISTS StudentSocialMediaUsage;
DROP TABLE IF EXISTS Student;
DROP TABLE IF EXISTS Platform;
DROP TABLE IF EXISTS RelationshipStatus;
DROP TABLE IF EXISTS AcademicLevel;
DROP TABLE IF EXISTS Country;
DROP TABLE IF EXISTS temp_table;


CREATE TABLE Country (
  country_id INT IDENTITY(1,1) PRIMARY KEY,
  country_name VARCHAR(15) NOT NULL UNIQUE
);

CREATE TABLE Platform (
  platform_id INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
  platform_name VARCHAR(9) NOT NULL UNIQUE
);

CREATE TABLE AcademicLevel (
  academic_level_id INT IDENTITY(1,1) PRIMARY KEY,
  academic_level_name VARCHAR(13) NOT NULL UNIQUE
);

CREATE TABLE RelationshipStatus (
  relationship_status_id INT IDENTITY(1,1) PRIMARY KEY,
  relationship_status_name VARCHAR(15) NOT NULL UNIQUE
);

CREATE TABLE Student (
  student_id INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
  age INT NOT NULL CHECK (10 < age AND age < 40), 
  gender VARCHAR(6) NOT NULL CHECK (gender IN ('Male', 'Female')),
  academic_level_id INT NOT NULL,
  country_id INT NOT NULL,
  relationship_status_id INT
)
ALTER TABLE Student
ADD CONSTRAINT FK_Student_academic_level_id
FOREIGN KEY(academic_level_id) REFERENCES AcademicLevel(academic_level_id);
ALTER TABLE Student
ADD CONSTRAINT FK_Student_country_id
FOREIGN KEY(country_id) REFERENCES Country(country_id);
ALTER TABLE Student
ADD CONSTRAINT FK_Student_relationship_status_id
FOREIGN KEY(relationship_status_id) REFERENCES RelationshipStatus(relationship_status_id );

CREATE TABLE StudentSocialMediaUsage (
   usage_id INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
   student_id INT NOT NULL,
   platform_id INT NOT NULL,
   avg_daily_hours DECIMAL(3,1) DEFAULT 6.0
)
ALTER TABLE StudentSocialMediaUsage
ADD CONSTRAINT FK_Student_Social_Media_Usage_student_id
FOREIGN KEY(student_id) REFERENCES Student(student_id);
ALTER TABLE StudentSocialMediaUsage
ADD CONSTRAINT FK_Student_Social_Media_Usage_platform_id
FOREIGN KEY(platform_id) REFERENCES Platform(platform_id);

CREATE TABLE Sleep(
   sleep_id INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
   student_id INT NOT NULL,
   hours_per_night NUMERIC(3,1) DEFAULT 8.0,
   sleep_performance AS CASE WHEN 5 <= hours_per_night THEN 'Good' ELSE 'Poor' END
)
ALTER TABLE Sleep
ADD CONSTRAINT FK_Sleep_student_id
FOREIGN KEY(student_id) REFERENCES Student(student_id);

CREATE TABLE MentalHealth(
   mental_health_id INT IDENTITY(1,1) PRIMARY KEY,
   student_id INT NOT NULL,
   overall_mental_health_score INT DEFAULT 5
)
ALTER TABLE MentalHealth
ADD CONSTRAINT FK_Mental_Health_student_id
FOREIGN KEY(student_id) REFERENCES Student(student_id);

CREATE TABLE Relationships(
   relationship_id INT IDENTITY(1,1) PRIMARY KEY,
   student_id INT NOT NULL,
   conflicts_over_social_media INT NOT NULL CHECK(0 <= conflicts_over_social_media)
)
ALTER TABLE Relationships
ADD CONSTRAINT FK_Relationships_student_id
FOREIGN KEY(student_id) REFERENCES Student(student_id);

CREATE TABLE AddictionAssessment(
   addiction_assessment_id INT IDENTITY(1,1) PRIMARY KEY,
   student_id INT NOT NULL,
   problematic_use_score INT NOT NULL CHECK(problematic_use_score BETWEEN 1 AND 10),
   addiction_indicator BIT NOT NULL CHECK(addiction_indicator IN (0,1))
)
ALTER TABLE  AddictionAssessment
ADD CONSTRAINT FK_Addiction_Assessment_student_id
FOREIGN KEY(student_id) REFERENCES Student(student_id);

-- Populating tables with data
DROP TABLE IF EXISTS temp_table;
CREATE TABLE temp_table(
  Student_ID                   INT NOT NULL PRIMARY KEY,
  Age                          INT NOT NULL,
  Gender                       VARCHAR(6) NOT NULL,
  Academic_Level               VARCHAR(13) NOT NULL,
  Country                      VARCHAR(15) NOT NULL,
  Avg_Daily_Usage_Hours        NUMERIC(3,1) NOT NULL,
  Most_Used_Platform           VARCHAR(9) NOT NULL,
  Affects_Academic_Performance VARCHAR(3) NOT NULL,
  Sleep_Hours_Per_Night        NUMERIC(3,1) NOT NULL,
  Mental_Health_Score          INT NOT NULL,
  Relationship_Status          VARCHAR(15) NOT NULL,
  Conflicts_Over_Social_Media  INT NOT NULL,
  Addicted_Score               INT NOT NULL
);


BULK INSERT temp_table
FROM '/var/opt/mssql/data/StudentsSocialMediaAddiction.csv'
WITH (
   FIRSTROW = 2,   
   FIELDTERMINATOR = ',',  
   ROWTERMINATOR = '0x0a', 
   TABLOCK
);

-- Country
INSERT INTO Country (country_name)
SELECT DISTINCT t.Country
FROM temp_table t;


-- Academic Level
INSERT INTO AcademicLevel (academic_level_name)
SELECT DISTINCT t.Academic_Level
FROM temp_table t;


-- Relationship Status
INSERT INTO RelationshipStatus (relationship_status_name)
SELECT DISTINCT t.Relationship_Status
FROM temp_table t;


-- Platform
INSERT INTO Platform (platform_name)
SELECT DISTINCT t.Most_Used_Platform
FROM temp_table t;

-- Student
SET IDENTITY_INSERT Student ON;

INSERT INTO Student(
   student_id,
   age,
   gender,
   academic_level_id,
   country_id,
   relationship_status_id
)
SELECT
   t.Student_ID,
   t.Age,
   t.Gender,
   al.academic_level_id,
   c.country_id,
   rs.relationship_status_id
FROM temp_table t
JOIN AcademicLevel al
   ON al.academic_level_name = t.Academic_Level
JOIN Country c
   ON c.country_name = t.Country
JOIN RelationshipStatus rs
   ON rs.relationship_status_name = t.Relationship_Status;

SET IDENTITY_INSERT Student OFF;

-- Student Social Media Usage
INSERT INTO StudentSocialMediaUsage (
   student_id,
   platform_id,
   avg_daily_hours
)
SELECT
   t.Student_ID,
   p.platform_id,
   t.Avg_Daily_Usage_Hours
FROM temp_table t
JOIN Platform p
   ON p.platform_name = t.Most_Used_Platform;

-- Sleep
INSERT INTO Sleep(
   student_id,
   hours_per_night
)
SELECT
   t.Student_ID,
   t.Sleep_Hours_Per_Night
FROM temp_table t;

-- Mental Health
INSERT INTO MentalHealth (
   student_id,
   overall_mental_health_score
)
SELECT
   t.Student_ID,
   t.Mental_Health_Score
FROM temp_table t;

-- Relationships
INSERT INTO Relationships (
   student_id,
   conflicts_over_social_media
)
SELECT
   t.Student_ID,
   t.Conflicts_Over_Social_Media
FROM temp_table t;

-- Addiction Assessment
INSERT INTO AddictionAssessment (
   student_id,
   problematic_use_score,
   addiction_indicator
)
SELECT
   t.Student_ID,
   t.Addicted_Score,
   CASE WHEN t.Addicted_Score >= 7 THEN 1 ELSE 0 END
FROM temp_table t;

/*
-- QUERY 1: Addiction Patterns by Platform
- Purpose:
   - Compare platforms by how strongly they are associated with addiction.
   - For each platform, show total users, number of addicted users, addiction rate,
and average daily usage for addicted vs. non-addicted students.
- Summary of Results:
   - The results show clear differences in addiction patterns across platforms.
   - WhatsApp users have the highest addiction rate at 100%, meaning every user marked WhatsApp
   as their primary platform is also flagged as addicted. They also average the highest daily usage at about 6.48 hours.
   - TikTok follows with an addiction rate of 86.36% and similarly high average usage among addicted
   users (5.52 hours). Instagram users show the lowest addiction rate of the three (61.45%) and lower usage hours overall.


- Managerial Implications:
   - This suggests that platforms like WhatsApp and TikTok may require targeted digital-wellbeing interventions,
   since a very large share of their users exhibit addictive behavior and spend substantial time online.
   - Schools or support offices could prioritize awareness campaigns or time-management resources for students who primarily use these high-risk platforms.
*/


-- Total users per platform
WITH PlatformTotals AS (
   SELECT
       p.platform_id,
       p.platform_name,
       COUNT(*) AS total_users
   FROM Platform p
   JOIN StudentSocialMediaUsage ssmu
       ON p.platform_id = ssmu.platform_id
   GROUP BY p.platform_id, p.platform_name
),


-- Addicted users per platform
AddictedUsers AS (
   SELECT
       p.platform_id,
       COUNT(*) AS addicted_users
   FROM Platform p
   JOIN StudentSocialMediaUsage ssmu
       ON p.platform_id = ssmu.platform_id
   JOIN AddictionAssessment aa
       ON ssmu.student_id = aa.student_id
   WHERE aa.addiction_indicator = 1
   GROUP BY p.platform_id
),


-- Average hours for addicted users
AvgAddicted AS (
   SELECT
       p.platform_id,
       AVG(ssmu.avg_daily_hours) AS avg_hours_addicted
   FROM Platform p
   JOIN StudentSocialMediaUsage ssmu
       ON p.platform_id = ssmu.platform_id
   JOIN AddictionAssessment aa
       ON ssmu.student_id = aa.student_id
   WHERE aa.addiction_indicator = 1
   GROUP BY p.platform_id
),


-- Average hours for non-addicted users
AvgNonAddicted AS (
   SELECT
       p.platform_id,
       AVG(ssmu.avg_daily_hours) AS avg_hours_non_addicted
   FROM Platform p
   JOIN StudentSocialMediaUsage ssmu
       ON p.platform_id = ssmu.platform_id
   JOIN AddictionAssessment aa
       ON ssmu.student_id = aa.student_id
   WHERE aa.addiction_indicator = 0
   GROUP BY p.platform_id
)


-- TOP 3 platforms by addiction %
SELECT TOP 3
   pt.platform_name,
   pt.total_users,
   ISNULL(au.addicted_users, 0) AS addicted_users,
   FORMAT(
       1.0 * ISNULL(au.addicted_users, 0) / pt.total_users,
       'P2'
   ) AS addiction_rate_percent,
   a1.avg_hours_addicted,
   a2.avg_hours_non_addicted
FROM PlatformTotals pt
LEFT JOIN AddictedUsers au
   ON pt.platform_id = au.platform_id
LEFT JOIN AvgAddicted a1
   ON pt.platform_id = a1.platform_id
LEFT JOIN AvgNonAddicted a2
   ON pt.platform_id = a2.platform_id
WHERE pt.total_users >= 30
ORDER BY
   1.0 * ISNULL(au.addicted_users, 0) / pt.total_users DESC;


/*
-- Query-2 High-Risk Student Profiles by Academic Level and Gender
- PURPOSE:
  - This query identifies which combinations of academic level and gender
  have the highest number and percentage of “high-risk” students.
  - A high-risk student is someone who is addicted, sleeps poorly, and reports
  at least three conflicts caused by social media. The goal is to see
  which groups may be affected the most by these overlapping issues.


- SUMMARY OF RESULTS:
  The results show that Undergraduate females have the highest high-risk
  rate at 6.21%, followed by Graduate males at 3.25%. These two groups
  meet all high-risk conditions more often than others, which suggests
  that the impact of addiction, sleep problems, and conflict is not evenly
  distributed across the student population.


- MANAGERIAL IMPLICATIONS:
  Based on the results, wellness programs should focus more attention on
  Undergraduate females and Graduate males since they show the highest
  risk levels. Targeted support—such as digital wellness workshops, sleep
  hygiene education, or proactive counseling check-ins—could be especially
  helpful for these groups. Directing resources to the groups with the
  highest need may improve overall student well-being.
*/
-- Total students per academic level + gender
WITH GroupTotals AS (
   SELECT
       s.academic_level_id,
       s.gender,
       COUNT(*) AS total_students
   FROM Student s
   GROUP BY s.academic_level_id, s.gender
),


-- High-risk students per academic level + gender
HighRisk AS (
   SELECT
       s.academic_level_id,
       s.gender,
       COUNT(*) AS high_risk_students
   FROM Student s
   JOIN AddictionAssessment aa
       ON s.student_id = aa.student_id
   JOIN Sleep sl
       ON s.student_id = sl.student_id
   JOIN Relationships r
       ON s.student_id = r.student_id
   WHERE aa.addiction_indicator = 1         
     AND sl.sleep_performance = 'Poor'      
     AND r.conflicts_over_social_media >= 3 
   GROUP BY s.academic_level_id, s.gender
)


-- High-risk counts and rates by academic level + gender
SELECT
   al.academic_level_name,
   hr.gender,
   gt.total_students,
   hr.high_risk_students,
   FORMAT(
       (1.0 * hr.high_risk_students / gt.total_students),
       'P2'
   ) AS high_risk_rate
FROM HighRisk hr
JOIN GroupTotals gt
   ON hr.academic_level_id = gt.academic_level_id
  AND hr.gender = gt.gender
JOIN AcademicLevel al
   ON hr.academic_level_id = al.academic_level_id
WHERE hr.high_risk_students >= 5      
ORDER BY
   1.0 * hr.high_risk_students / gt.total_students DESC;


/*
-- Query-3
- PURPOSE:
  This query compares overall wellness patterns across academic levels by
  looking at average sleep hours, poor-sleep percentage, addiction scores,
  and mental health scores. The goal is to understand which groups may be
  experiencing more strain and how addiction and sleep relate to their
  well-being.


- SUMMARY OF RESULTS:
  High School students show the most concerning patterns. They sleep the
  least (about 5.46 hours), have a very high rate of poor sleep (92.59%),
  and also show the highest addiction score. Undergraduate and Graduate
  students sleep more and experience far fewer sleep issues, with mental
  health scores being similar across all three groups.


- MANAGERIAL IMPLICATIONS:
  High School students should be the top priority for wellness support,
  especially around healthy digital habits and sleep routines. Although
  college-level groups perform better, regular wellness programming is
  still recommended. Tailoring interventions to each academic level can
  help address the specific challenges they face and improve student
  well-being.
*/


WITH Wellness AS (
   SELECT
       al.academic_level_name,
       sl.hours_per_night,
       sl.sleep_performance,
       aa.problematic_use_score,
       aa.addiction_indicator,
       mh.overall_mental_health_score
   FROM Student s
   JOIN AcademicLevel al ON al.academic_level_id = s.academic_level_id
   JOIN Sleep sl ON sl.student_id = s.student_id
   JOIN AddictionAssessment aa ON aa.student_id = s.student_id
   JOIN MentalHealth mh ON mh.student_id = s.student_id
),


-- Total students + averages per level
LevelTotals AS (
   SELECT
       academic_level_name,
       COUNT(*) AS total_students,
       AVG(hours_per_night) AS avg_sleep_hours,
       AVG(problematic_use_score) AS avg_addiction_score,
       AVG(overall_mental_health_score) AS avg_mental_health
   FROM Wellness
   GROUP BY academic_level_name
),

-- How many have poor sleep per level
LevelPoorSleep AS (
   SELECT
       academic_level_name,
       COUNT(*) AS poor_sleep_students
   FROM Wellness
   WHERE sleep_performance = 'Poor'
   GROUP BY academic_level_name
),


-- How many are addicted per level
LevelAddicted AS (
   SELECT
       academic_level_name,
       COUNT(*) AS addicted_students
   FROM Wellness
   WHERE addiction_indicator = 1
   GROUP BY academic_level_name
)


SELECT
   lt.academic_level_name,
   lt.avg_sleep_hours,
   FORMAT(
       1.0 * ISNULL(lps.poor_sleep_students, 0) / lt.total_students,
       'P2'
   ) AS percent_poor_sleep,
   lt.avg_addiction_score,
   FORMAT(
       1.0 * ISNULL(la.addicted_students, 0) / lt.total_students,
       'P2'
   ) AS percent_addicted,
   lt.avg_mental_health
FROM LevelTotals lt
LEFT JOIN LevelPoorSleep lps
   ON lt.academic_level_name = lps.academic_level_name
LEFT JOIN LevelAddicted la
   ON lt.academic_level_name = la.academic_level_name
ORDER BY lt.avg_addiction_score DESC;

/*
-- Query 4: Social Media Usage Across Countries
- PURPOSE:
  This query compares social media behavior across countries by looking at
  three things for each country: average daily usage hours, average addiction
  score, and average sleep hours. The goal is to see whether students in some
  countries appear to spend more time on social media and whether that seems
  related to higher addiction scores or less sleep.


- SUMMARY OF RESULTS:
  The result set contains 110 rows, one for each country in the dataset.
  At the top of the list (when ordered by usage), countries such as the USA,
  UAE, Mexico, and Ecuador show some of the highest average usage hours
  (around 6.3–6.9 hours per day). Their average addiction scores are also
  relatively high (mostly between 7 and 9), while average sleep hours tend
  to be in the 5–6 hour range. Other countries further down the list show
  slightly lower usage hours and similar or slightly higher sleep hours,
  suggesting some variation but generally heavy usage across many regions.


- MANAGERIAL IMPLICATIONS:
  These patterns suggest that concerns about social media overuse are not
  limited to a single country, but some countries may have slightly higher
  risk due to both high usage and strong addiction scores. For schools or
  organizations working in multiple regions, it could be useful to start
  with awareness campaigns and digital-wellbeing programs in countries with
  the highest average usage, while still recognizing that students in many
  countries are using social media for long hours and may also need support.
*/

WITH BaseData AS (
   SELECT
       c.country_name,
       ssmu.avg_daily_hours,
       aa.problematic_use_score,
       sl.hours_per_night
   FROM Student s
   JOIN Country c ON c.country_id = s.country_id
   JOIN StudentSocialMediaUsage ssmu ON s.student_id = ssmu.student_id
   JOIN AddictionAssessment aa ON s.student_id = aa.student_id
   JOIN Sleep sl ON s.student_id = sl.student_id
),
CountryStats AS (
   SELECT
       country_name,
       AVG(avg_daily_hours) AS avg_usage_hours,
       AVG(problematic_use_score) AS avg_addiction_score,
       AVG(hours_per_night) AS avg_sleep_hours
   FROM BaseData
   GROUP BY country_name
)

SELECT
   country_name,
   avg_usage_hours,
   avg_addiction_score,
   avg_sleep_hours
FROM CountryStats
ORDER BY avg_usage_hours DESC;

/*
-- Query 5: Conflicts and Mental Health Across Gender
- PURPOSE:
  This query compares average conflict levels and mental health scores
  between male and female students. The goal is to see whether one gender
  experiences more social-media-related conflicts or shows different levels
  of mental well-being.


- SUMMARY OF RESULTS:
  The results show that both genders report the same average number of
  conflicts (2 per student) and the same average mental health score (6).
  This indicates that, in this dataset, male and female students have very
  similar experiences when it comes to conflicts arising from social media
  and overall mental well-being.


- MANAGERIAL IMPLICATIONS:
  Since the differences between genders are minimal, interventions related
  to conflict reduction or mental-health support should be offered broadly
  rather than targeted at one gender. The findings suggest that both groups
  face comparable levels of stress or conflict, so general wellness and
  digital-wellbeing programs would likely benefit the entire student body.
*/

WITH GenderData AS (
   SELECT s.gender,
   r.conflicts_over_social_media AS conflicts,
   mh.overall_mental_health_score AS mental_health
   FROM Student s
   JOIN Relationships r ON s.student_id = r.student_id
   JOIN MentalHealth mh ON s.student_id = mh.student_id
),
GenderStats AS (
   SELECT
       gender,
       AVG(conflicts) AS avg_conflicts,
       AVG(mental_health) AS avg_mental_health
   FROM GenderData
   GROUP BY gender
)
SELECT
   gender,
   avg_conflicts,
   avg_mental_health
FROM GenderStats
ORDER BY avg_conflicts DESC;
GO

/*
Query 6: Stored procedure to examine addiction, mental health, and conflicts across age ranges


- PURPOSE:
 This stored procedure is designed to analyze how addiction,
 mental health, and social-media-related conflicts vary across
 different age ranges. It takes a title and a minimum and maximum
 age as parameters, so it can be reused for any age band we want
 to study.


- SUMMARY OF RESULTS:
 When we call the procedure for several age ranges (for example,
 18–20, 21–22, and 23–24), it returns one row per range with the
 percentage of students flagged as addicted, their average mental
 health score, and their average number of conflicts. This makes
 it easy to compare which age groups show higher addiction and
 conflict levels and whether those groups also tend to have lower
 mental health scores.


- MANAGERIAL IMPLICATIONS:
 This procedure can be used by analysts or student support staff
 to quickly identify which age ranges may need more attention.
 Age groups with higher addiction percentages and more conflicts,
 especially if paired with lower mental health scores, could be
 targeted with age-appropriate digital-wellbeing programs,
 counseling outreach, or workshops about healthy online behavior.
*/

CREATE OR ALTER PROCEDURE data_across_age
 @title   VARCHAR(40),
 @min_age INT,
 @max_age INT
AS
BEGIN
   WITH cte_age_data AS (
       SELECT
           a.addiction_indicator,
           ml.overall_mental_health_score AS mh_score,
           r.conflicts_over_social_media  AS conflicts
       FROM Student s
       JOIN AddictionAssessment a ON s.student_id = a.student_id
       JOIN Relationships r       ON s.student_id = r.student_id
       JOIN MentalHealth ml       ON s.student_id = ml.student_id
       WHERE s.age BETWEEN @min_age AND @max_age
   )
   SELECT
       @title AS age_range,
       -- percentage of students with addiction_indicator = 1
       AVG(1.0 * addiction_indicator) * 100 AS addiction_percentage,
       AVG(mh_score)                        AS average_mental_health_score,
       AVG(1.0 * conflicts)                 AS average_number_of_conflicts
   FROM cte_age_data;
END;
GO


-- Temporary table to collect results from multiple age ranges
DROP TABLE IF EXISTS #age_data;

CREATE TABLE #age_data (
   age_range                    VARCHAR(40),
   addiction_percentage         FLOAT,
   average_mental_health_score  FLOAT,
   average_number_of_conflicts  FLOAT
);

INSERT INTO #age_data
EXEC data_across_age @title = 'young adults', @min_age = 18, @max_age = 20;


INSERT INTO #age_data
EXEC data_across_age @title = 'mid adults', @min_age = 21, @max_age = 22;


INSERT INTO #age_data
EXEC data_across_age @title = 'older adults', @min_age = 23, @max_age = 24;


SELECT *
FROM #age_data;
GO












