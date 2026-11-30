-- Sample events for testing. Spring Boot runs this file at startup, after schema.sql.
-- Each INSERT only runs if an event with that title doesn't exist yet,
-- so restarting the app doesn't create duplicates.

-- categories and audiences go in first, then events,
-- then event_audiences (which needs both an event id and an audience id).
 
-- CATEGORIES
-- "ON CONFLICT (name) DO NOTHING": name is UNIQUE, so if a category with that
-- name already exists, Postgres skips that row instead of throwing an error.
INSERT INTO categories (name, description) VALUES
    ('Internal',              'Staff-only events run by Career Services'),
    ('Career Fair',           'Many employers recruiting in one place'),
    ('Workshop',              'Hands-on session to build a career skill'),
    ('Employer Info Session', 'One company presents its roles and culture'),
    ('Networking',            'Meet professionals, alumni and peers'),
    ('Panel',                 'Several speakers answer questions on a topic')
ON CONFLICT (name) DO NOTHING;
 
-- AUDIENCES
INSERT INTO audiences (name, description) VALUES
    ('All Students',              'Open to every enrolled student'),
    ('Freshmen',                  'First-year undergraduates'),
    ('Sophomores',                'Second-year undergraduates'),
    ('Juniors',                   'Third-year undergraduates'),
    ('Seniors',                   'Fourth-year undergraduates'),
    ('Graduate Students',         'Master''s and PhD students'),
    ('Alumni',                    'Graduates of the university'),
    ('CS Majors',                 'Computer Science majors'),
    ('IT Majors',                 'Information Technology majors'),
    ('International Students',    'Students on a student visa'),
    ('First-Generation Students', 'First in their family to attend college'),
    ('Staff',                     'Career Services and university staff')
ON CONFLICT (name) DO NOTHING;
 
-- EVENTS
-- events has no UNIQUE column besides id, so ON CONFLICT can't help here.
-- Instead each INSERT ... SELECT ... WHERE NOT EXISTS only adds the event
-- if no event with that title is there yet.
-- Dates run from Oct to Dec 2026, with a few on the same day, so the
-- calendar's day, week and month views all have something to show.
-- The audience column is plain text for display; event_audiences (section 4)
-- holds the same audiences as real links.

-- Unlimited capacity (0): anyone can register.
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'Fall Career Fair', 'Career Services', '2026-10-28', '10:00', 'EagleBank Arena', 'Career Fair', 'All Students', 'In-person', 0
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Fall Career Fair');

-- Limited capacity: 30 seats.
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'Resume Workshop', 'Career Services', '2026-10-20', '15:00', 'Horizon Hall 2400', 'Workshop', 'All Students', 'In-person', 30
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Resume Workshop');

-- ONE seat: use this to test "event full". The first student gets it, the second gets 409 EVENT_FULL.
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'Capital One Tech Talk', 'Capital One', '2026-10-22', '17:30', 'Johnson Center', 'Employer Info Session', 'All Students', 'Virtual', 1
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Capital One Tech Talk');

INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'LinkedIn Profile Lab', 'Career Services', '2026-10-27', '12:00', 'Johnson Center 239', 'Workshop', 'Freshmen, Sophomores', 'In-person', 25
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'LinkedIn Profile Lab');
 
-- Same day as the Fall Career Fair: tests two events on one calendar day.
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'Women in Tech Networking Night', 'Women in Computing', '2026-10-28', '18:00', 'Horizon Hall 1010', 'Networking', 'CS Majors, IT Majors', 'In-person', 60
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Women in Tech Networking Night');
 
-- Has a register_link (the optional column), so we list it in the column list too.
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, register_link, capacity)
SELECT 'Deloitte Info Session', 'Deloitte', '2026-10-29', '17:00', 'Zoom', 'Employer Info Session', 'Juniors, Seniors', 'Virtual', 'https://example.com/register/deloitte-info-session', 0
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Deloitte Info Session');
 
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, capacity)
SELECT 'Mock Technical Interviews', 'CS Department', '2026-11-03', '14:00', 'Nguyen Engineering 1103', 'Workshop', 'CS Majors, Juniors, Seniors', 'In-person', 12
WHERE NOT EXISTS (SELECT 1 FROM events WHERE event_title = 'Mock Technical Interviews');

-- UPCOMING EVENTS (MASON-50): future-dated samples, so Home's "Coming up" and the
-- search bar have something to show. Their audiences are already linked below.
-- Same rule as above: a row is only added if no event with that title exists yet.
-- (Cindy's block from 8b3afa6, restored: it was dropped by mistake in efb0e41.)
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, register_link, capacity)
SELECT v.title, v.host, v.event_date::date, v.event_time::time, v.location, v.category, v.audience, v.format, NULL, v.capacity
FROM (VALUES
    ('Federal Careers Info Session', 'Office of Personnel Management', '2026-11-19', '16:00', 'Zoom',                       'Employer Info Session', 'All Students','Virtual', 0),
    ('Salary Negotiation 101', 'Career Services','2026-11-24','13:00','Johnson Center 240','Workshop', 'Seniors, Graduate Students','In-person', 40),
    ('Cybersecurity Careers Networking Hour', 'GMU Cyber Club', '2026-12-03', '18:00', 'Horizon Hall 1010',        'Networking', 'CS Majors, IT Majors', 'In-person', 60),
    ('First-Gen Career Mixer', 'Career Services', '2026-12-08', '17:30', 'Merten Hall 1200', 'Networking', 'First-Generation Students', 'In-person', 50),
    ('Career Services Staff Training','Career Services','2026-12-10', '10:00', 'SUB I, Room 3B', 'Internal', 'Staff', 'In-person', 20),
    ('Grad School Panel: Is a Master''s Worth It?', 'Graduate Admissions', '2027-01-27', '16:30', 'Zoom', 'Panel', 'Juniors, Seniors, International Students','Virtual', 0),
    ('Alumni in Industry Panel', 'GMU Alumni Association', '2027-02-04', '18:00', 'Fenwick Library Atrium', 'Panel', 'All Students, Alumni','In-person', 120),
    ('Spring Internship Fair','Career Services', '2027-02-11', '11:00', 'EagleBank Arena','Career Fair', 'All Students', 'In-person', 0)
) AS v(title, host, event_date, event_time, location, category, audience, format, capacity)
WHERE NOT EXISTS (SELECT 1 FROM events e WHERE e.event_title = v.title);

-- MORE UPCOMING EVENTS: Dec 2026 - Mar 2027, so the calendar has something in every
-- month of the demo and of next semester. Dec 3 (demo day) has three events, which
-- fills the day view. "One-on-One Resume Review" has ONE seat: the first student gets
-- it, the next one can join the waitlist (MASON-18), and staff see the line (MASON-19).
INSERT INTO events (event_title, host, event_date, event_time, location, category, audience, format, register_link, capacity)
SELECT v.title, v.host, v.event_date::date, v.event_time::time, v.location, v.category, v.audience, v.format, NULL, v.capacity
FROM (VALUES
    ('One-on-One Resume Review',                  'Career Services',          '2026-12-02', '14:00', 'Horizon Hall 2400',       'Workshop',              'All Students',                     'In-person', 1),
    ('Amazon Software Engineering Info Session',  'Amazon',                   '2026-12-03', '12:00', 'Zoom',                    'Employer Info Session', 'CS Majors, IT Majors',             'Virtual',   0),
    ('Interview Prep: The STAR Method',           'Career Services',          '2026-12-03', '15:00', 'Johnson Center 240',      'Workshop',              'All Students',                     'In-person', 30),
    ('Booz Allen Hamilton Tech Talk',             'Booz Allen Hamilton',      '2026-12-04', '17:00', 'Zoom',                    'Employer Info Session', 'CS Majors, Juniors, Seniors',      'Virtual',   0),
    ('Winter Break Job Search Kickoff',           'Career Services',          '2026-12-09', '12:00', 'Zoom',                    'Workshop',              'All Students',                     'Virtual',   0),
    ('Accenture Federal Services Info Session',   'Accenture Federal Services','2026-12-15', '16:00', 'Zoom',                   'Employer Info Session', 'Juniors, Seniors',                 'Virtual',   0),
    ('Elevator Pitch Practice',                   'Career Services',          '2027-01-21', '13:00', 'Zoom',                    'Workshop',              'Freshmen, Sophomores',             'Virtual',   25),
    ('CPT and OPT: Job Search for International Students', 'Office of International Programs', '2027-01-26', '15:00', 'Zoom', 'Workshop',             'International Students',           'Virtual',   0),
    ('Career Fair Prep Workshop',                 'Career Services',          '2027-01-28', '15:00', 'Horizon Hall 2400',       'Workshop',              'All Students',                     'In-person', 40),
    ('Microsoft Info Session',                    'Microsoft',                '2027-02-09', '17:00', 'Zoom',                    'Employer Info Session', 'CS Majors, IT Majors',             'Virtual',   0),
    ('Startup and Small Company Networking Night','Mason Innovation Exchange','2027-02-17', '18:00', 'Merten Hall 1200',        'Networking',            'CS Majors, IT Majors, Alumni',     'In-person', 80),
    ('Women in Tech Leadership Panel',            'Women in Computing',       '2027-02-23', '17:30', 'Fenwick Library Atrium',  'Panel',                 'All Students',                     'In-person', 100),
    ('Government and Defense Career Fair',        'Career Services',          '2027-03-03', '10:00', 'EagleBank Arena',         'Career Fair',           'All Students',                     'In-person', 0),
    ('Summer Internship Last-Call Workshop',      'Career Services',          '2027-03-10', '12:00', 'Johnson Center 239',      'Workshop',              'Sophomores, Juniors',              'In-person', 30),
    ('Graduate Student Networking Reception',     'Graduate Division',        '2027-03-18', '18:00', 'Merten Hall 1200',        'Networking',            'Graduate Students',                'In-person', 70)
) AS v(title, host, event_date, event_time, location, category, audience, format, capacity)
WHERE NOT EXISTS (SELECT 1 FROM events e WHERE e.event_title = v.title);

-- 4. EVENT_AUDIENCES (links each event to its audiences)
-- We don't know the ids ahead of time (the database picks them), so we look
-- them up by event title and audience name:
--   - VALUES (...) builds a small temporary table of (title, audience name) pairs
--   - JOIN events    matches each title to its event id
--   - JOIN audiences matches each audience name to its audience id
-- ON CONFLICT DO NOTHING skips pairs that are already linked (the primary key
-- is (event_id, audience_id), so a repeat would otherwise be an error).
INSERT INTO event_audiences (event_id, audience_id)
SELECT e.id, a.id
FROM (VALUES
    ('Fall Career Fair',                            'All Students'),
    ('Resume Workshop',                             'All Students'),
    ('Capital One Tech Talk',                       'All Students'),
    ('LinkedIn Profile Lab',                        'Freshmen'),
    ('LinkedIn Profile Lab',                        'Sophomores'),
    ('Women in Tech Networking Night',              'CS Majors'),
    ('Women in Tech Networking Night',              'IT Majors'),
    ('Deloitte Info Session',                       'Juniors'),
    ('Deloitte Info Session',                       'Seniors'),
    ('Mock Technical Interviews',                   'CS Majors'),
    ('Mock Technical Interviews',                   'Juniors'),
    ('Mock Technical Interviews',                   'Seniors'),
    ('Grad School Panel: Is a Master''s Worth It?', 'Juniors'),
    ('Grad School Panel: Is a Master''s Worth It?', 'Seniors'),
    ('Grad School Panel: Is a Master''s Worth It?', 'International Students'),
    ('Federal Careers Info Session',                'All Students'),
    ('Spring Internship Fair',                      'All Students'),
    ('First-Gen Career Mixer',                      'First-Generation Students'),
    ('Salary Negotiation 101',                      'Seniors'),
    ('Salary Negotiation 101',                      'Graduate Students'),
    ('Alumni in Industry Panel',                    'All Students'),
    ('Alumni in Industry Panel',                    'Alumni'),
    ('Career Services Staff Training',              'Staff'),
    ('Cybersecurity Careers Networking Hour',       'CS Majors'),
    ('Cybersecurity Careers Networking Hour',       'IT Majors'),
    ('One-on-One Resume Review',                    'All Students'),
    ('Amazon Software Engineering Info Session',    'CS Majors'),
    ('Amazon Software Engineering Info Session',    'IT Majors'),
    ('Interview Prep: The STAR Method',             'All Students'),
    ('Booz Allen Hamilton Tech Talk',               'CS Majors'),
    ('Booz Allen Hamilton Tech Talk',               'Juniors'),
    ('Booz Allen Hamilton Tech Talk',               'Seniors'),
    ('Winter Break Job Search Kickoff',             'All Students'),
    ('Accenture Federal Services Info Session',     'Juniors'),
    ('Accenture Federal Services Info Session',     'Seniors'),
    ('Elevator Pitch Practice',                     'Freshmen'),
    ('Elevator Pitch Practice',                     'Sophomores'),
    ('CPT and OPT: Job Search for International Students', 'International Students'),
    ('Career Fair Prep Workshop',                   'All Students'),
    ('Microsoft Info Session',                      'CS Majors'),
    ('Microsoft Info Session',                      'IT Majors'),
    ('Startup and Small Company Networking Night',  'CS Majors'),
    ('Startup and Small Company Networking Night',  'IT Majors'),
    ('Startup and Small Company Networking Night',  'Alumni'),
    ('Women in Tech Leadership Panel',              'All Students'),
    ('Government and Defense Career Fair',          'All Students'),
    ('Summer Internship Last-Call Workshop',        'Sophomores'),
    ('Summer Internship Last-Call Workshop',        'Juniors'),
    ('Graduate Student Networking Reception',       'Graduate Students')
) AS link(event_title, audience_name)
JOIN events   e ON e.event_title = link.event_title
JOIN audiences a ON a.name        = link.audience_name
ON CONFLICT DO NOTHING;


-- OPPORTUNITIES (MASON-13): sample job and internship postings.
-- Same idea as the events above: a row is only added if no posting with that title exists yet.
INSERT INTO opportunity (title, employer, job_type, description, link, deadline, date_posted)
SELECT v.title, v.employer, v.job_type, v.description, v.link, v.deadline::date, CURRENT_DATE
FROM (VALUES
    ('Software Engineering Intern, Summer 2027', 'Capital One', 'Internship',
     'Build features for customer-facing apps with a mentor on an agile team. Open to CS and IT majors graduating in 2028 or 2029.',
     'https://www.capitalonecareers.com/', '2026-12-15'),
    ('Cyber Analyst Intern', 'Deloitte', 'Internship',
     'Help clients find and fix security risks. U.S. citizenship required for some projects.',
     'https://apply.deloitte.com/', '2027-01-10'),
    ('Associate Software Developer', 'Booz Allen Hamilton', 'Full-time',
     'Entry-level developer role on government technology projects in McLean, VA. Starts summer 2027.',
     'https://careers.boozallen.com/', '2027-02-01'),
    ('IT Help Desk Assistant', 'GMU Information Technology Services', 'On-campus',
     'Part-time student job answering tech support questions, 10-15 hours a week on the Fairfax campus.',
     'https://jobs.gmu.edu/', '2026-12-01'),
    ('Research Assistant, Human-Computer Interaction Lab', 'GMU Department of Computer Science', 'On-campus',
     'Help run user studies and analyze data for accessibility research. Paid, about 10 hours a week.',
     'https://cs.gmu.edu/', '2027-01-20')
) AS v(title, employer, job_type, description, link, deadline)
WHERE NOT EXISTS (SELECT 1 FROM opportunity o WHERE o.title = v.title);

-- RESOURCES (MASON-7 / MASON-11 / MASON-12): the prep resources directory.
-- Same idea as the opportunities above: a row is only added if no resource with that title exists yet.
--   user_id ...0002 = staff@gmu.edu   (Career Services posts are approved right away)
--   user_id ...0003 = jdoe@gmu.edu    (student-token)   user_id ...0004 = grad@gmu.edu (student2-token)
-- The two "pending" rows give the staff review queue something to show, and let
-- student-token try editing/deleting a pending submission.
INSERT INTO resource (user_id, owner, title, description, resource_type, industry, link, status)
SELECT v.user_id::uuid, v.owner, v.title, v.description, v.resource_type, v.industry, v.link, v.status
FROM (VALUES
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Tech resume checklist',
     'One-page format, project bullets that show impact, and the skills section recruiters scan first.',
     'Resume & Cover Letter', 'Technology', 'https://careers.gmu.edu/', 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Behavioral question bank (STAR)',
     'Common "tell me about a time" questions with a STAR worksheet to plan your stories.',
     'Interview Questions', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000004', 'Student submission', 'Technical interview prep: data structures',
     'Arrays, hash maps, trees and graphs: what to review and how to talk through your approach.',
     'Interview Questions', 'Technology', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Negotiating your first offer',
     'How to research a range, what to say on the call, and what else you can ask for besides salary.',
     'Salary Negotiation', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', '30-second pitch templates',
     'Fill-in templates for career fairs and info sessions, with examples for different class years.',
     'Elevator Pitch', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Applying for government internships',
     'Federal resumes, job-board searches and security clearance basics, step by step.',
     'Application Tips', 'Government', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000004', 'Student submission', 'Cover letter template for IT support roles',
     'A short template that connects help-desk and lab experience to the job posting.',
     'Resume & Cover Letter', 'Technology', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Practice interviews with a peer',
     'Pair up with another student for a mock interview and get private feedback afterwards.',
     'Practice Tools', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Landing your first internship',
     'Where freshmen and sophomores can find early programs, and what to put on a resume with little experience.',
     'Application Tips', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000004', 'Student submission', 'Senior job search timeline',
     'When full-time recruiting opens, how to track offers, and how to handle deadlines that overlap.',
     'Application Tips', 'All industries', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000002', 'Career Services', 'Explaining your research to employers',
     'How to describe a thesis or research project to industry interviewers in plain language.',
     'Interview Questions', 'Research', NULL, 'approved'),
    ('00000000-0000-0000-0000-000000000003', 'Student submission', 'Questions I was asked at a fintech career fair',
     'Five questions recruiters asked me at the fall fair, and the short answers that got me a second interview.',
     'Interview Questions', 'Finance', NULL, 'pending'),
    ('00000000-0000-0000-0000-000000000004', 'Student submission', 'Free mock coding interview sites',
     'A short list of free sites where you can practice timed coding problems before a technical interview.',
     'Practice Tools', 'Technology', NULL, 'pending')
) AS v(user_id, owner, title, description, resource_type, industry, link, status)
WHERE NOT EXISTS (SELECT 1 FROM resource r WHERE r.title = v.title);

-- RESOURCE_AUDIENCES: which majors / class years each resource is for (same lookup as event_audiences).
INSERT INTO resource_audiences (resource_id, audience_id)
SELECT r.id, a.id
FROM (VALUES
    ('Tech resume checklist',                          'CS Majors'),
    ('Tech resume checklist',                          'IT Majors'),
    ('Behavioral question bank (STAR)',                'All Students'),
    ('Technical interview prep: data structures',      'CS Majors'),
    ('Negotiating your first offer',                   'All Students'),
    ('30-second pitch templates',                      'All Students'),
    ('Applying for government internships',            'CS Majors'),
    ('Applying for government internships',            'IT Majors'),
    ('Cover letter template for IT support roles',     'IT Majors'),
    ('Practice interviews with a peer',                'All Students'),
    ('Landing your first internship',                  'Freshmen'),
    ('Landing your first internship',                  'Sophomores'),
    ('Senior job search timeline',                     'Juniors'),
    ('Senior job search timeline',                     'Seniors'),
    ('Explaining your research to employers',          'Graduate Students'),
    ('Questions I was asked at a fintech career fair', 'All Students'),
    ('Free mock coding interview sites',               'CS Majors')
) AS link(title, audience_name)
JOIN resource  r ON r.title = link.title
JOIN audiences a ON a.name  = link.audience_name
ON CONFLICT DO NOTHING;
