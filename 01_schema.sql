-- DUBIDU - Database Technology Lab
-- 1. Struktur database: tipe ENUM, tabel, primary key, unique, index, foreign key.
-- Jalankan di database KOSONG, misalnya dubidu_lab.

CREATE TYPE "ApplicationStatus" AS ENUM (
    'PENDING',
    'ACCEPTED',
    'REJECTED',
    'CANCELLED'
);

CREATE TYPE "ConsultationStatus" AS ENUM (
    'PENDING_PAYMENT',
    'CONFIRMED',
    'COMPLETED',
    'CANCELLED'
);

CREATE TYPE "ConsultationType" AS ENUM (
    'VIDEO',
    'CALL',
    'CHAT'
);

CREATE TYPE "DocumentType" AS ENUM (
    'KTP',
    'IJAZAH',
    'SERTIFIKAT',
    'CV',
    'LAINNYA'
);

CREATE TYPE "EngagementStatus" AS ENUM (
    'ACTIVE',
    'COMPLETED',
    'CANCELLED'
);

CREATE TYPE "Gender" AS ENUM (
    'MALE',
    'FEMALE'
);

CREATE TYPE "Initiator" AS ENUM (
    'PARENT',
    'TEACHER'
);

CREATE TYPE "Mood" AS ENUM (
    'SENANG',
    'TENANG',
    'BIASA',
    'REWEL',
    'SEDIH'
);

CREATE TYPE "NeedCategory" AS ENUM (
    'KOMUNIKASI',
    'PERILAKU',
    'SOSIAL',
    'AKADEMIK',
    'SENSORIK'
);

CREATE TYPE "NotificationCategory" AS ENUM (
    'CHAT',
    'BOOKING',
    'LAPORAN',
    'LAINNYA'
);

CREATE TYPE "PaymentMethodType" AS ENUM (
    'QRIS',
    'BANK_TRANSFER'
);

CREATE TYPE "PaymentPurpose" AS ENUM (
    'CONSULTATION',
    'ENGAGEMENT',
    'SUBSCRIPTION'
);

CREATE TYPE "PaymentStatus" AS ENUM (
    'PENDING',
    'PAID',
    'FAILED',
    'EXPIRED',
    'VERIFYING'
);

CREATE TYPE "PlanType" AS ENUM (
    'MONTHLY',
    'YEARLY'
);

CREATE TYPE "Role" AS ENUM (
    'PARENT',
    'TEACHER',
    'PSYCHOLOGIST',
    'ADMIN'
);

CREATE TYPE "SchoolLevel" AS ENUM (
    'TK',
    'SD',
    'SMP'
);

CREATE TYPE "SessionStatus" AS ENUM (
    'SCHEDULED',
    'DONE',
    'CANCELLED'
);

CREATE TYPE "Skill" AS ENUM (
    'SPEECH',
    'COMMUNICATION',
    'ADHD',
    'SENSORY',
    'SOCIAL',
    'AUTISM',
    'ACADEMIC'
);

CREATE TYPE "VerificationStatus" AS ENUM (
    'UNVERIFIED',
    'PENDING',
    'VERIFIED',
    'REJECTED'
);

CREATE TABLE "Application" (
    id text NOT NULL,
    "childId" text NOT NULL,
    "teacherUserId" text NOT NULL,
    "initiatedBy" "Initiator" NOT NULL,
    status "ApplicationStatus" DEFAULT 'PENDING'::"ApplicationStatus" NOT NULL,
    message text,
    "matchScore" integer,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "respondedAt" timestamp(3) without time zone
);

CREATE TABLE "Child" (
    id text NOT NULL,
    "parentId" text NOT NULL,
    name text NOT NULL,
    "fullName" text NOT NULL,
    "birthDate" date,
    gender "Gender",
    "schoolLevel" "SchoolLevel",
    grade text,
    "schoolName" text,
    domicile text,
    diagnosis text,
    "medicalRecordUrl" text,
    "homeNotes" text,
    "avatarUrl" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);

CREATE TABLE "ChildNeed" (
    "childId" text NOT NULL,
    "needOptionId" text NOT NULL
);

CREATE TABLE "CommunityPost" (
    id text NOT NULL,
    "authorId" text NOT NULL,
    text text NOT NULL,
    topic text NOT NULL,
    photos text[],
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "Consultation" (
    id text NOT NULL,
    "parentId" text NOT NULL,
    "psychologistId" text NOT NULL,
    "childId" text,
    "slotId" text,
    type "ConsultationType" NOT NULL,
    "scheduledAt" timestamp(3) without time zone NOT NULL,
    "durationMin" integer NOT NULL,
    "basePrice" integer NOT NULL,
    discount integer DEFAULT 0 NOT NULL,
    "promoCode" text,
    "finalPrice" integer NOT NULL,
    status "ConsultationStatus" DEFAULT 'PENDING_PAYMENT'::"ConsultationStatus" NOT NULL,
    complaint text,
    observation text,
    recommendation text,
    "followUp" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "meetingProvider" text,
    "meetingRoom" text,
    "meetingUrl" text
);

CREATE TABLE "Engagement" (
    id text NOT NULL,
    "applicationId" text,
    "childId" text NOT NULL,
    "teacherUserId" text NOT NULL,
    "parentId" text NOT NULL,
    status "EngagementStatus" DEFAULT 'ACTIVE'::"EngagementStatus" NOT NULL,
    "ratePerSession" integer NOT NULL,
    "totalSessions" integer NOT NULL,
    frequency text,
    location text,
    phase text,
    "startDate" date,
    "endDate" date,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "MatchSkip" (
    id text NOT NULL,
    "actorId" text NOT NULL,
    "childId" text NOT NULL,
    "teacherUserId" text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "MoodCheckin" (
    id text NOT NULL,
    "childId" text NOT NULL,
    "userId" text NOT NULL,
    date date NOT NULL,
    mood "Mood" NOT NULL,
    note text,
    "pointsEarned" integer NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "NeedOption" (
    id text NOT NULL,
    category "NeedCategory" NOT NULL,
    label text NOT NULL,
    "order" integer DEFAULT 0 NOT NULL,
    skill "Skill"
);

CREATE TABLE "Notification" (
    id text NOT NULL,
    "userId" text NOT NULL,
    category "NotificationCategory" NOT NULL,
    icon text,
    tone text,
    title text NOT NULL,
    body text NOT NULL,
    tag text,
    action text,
    link text,
    "readAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "Payment" (
    id text NOT NULL,
    "userId" text NOT NULL,
    purpose "PaymentPurpose" NOT NULL,
    "referenceId" text NOT NULL,
    "invoiceNo" text NOT NULL,
    amount integer NOT NULL,
    status "PaymentStatus" DEFAULT 'PENDING'::"PaymentStatus" NOT NULL,
    method text,
    "payeeUserId" text,
    "payeeAmount" integer,
    "paidAt" timestamp(3) without time zone,
    "expiresAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "gatewayPayload" jsonb,
    "gatewayStatus" text,
    "paymentType" text,
    "redirectUrl" text,
    "snapToken" text,
    "amountDue" integer,
    "manualMethodId" text,
    "proofNote" text,
    "proofSenderName" text,
    "proofSubmittedAt" timestamp(3) without time zone,
    "proofUrl" text,
    "rejectReason" text,
    "uniqueCode" integer,
    "verifiedAt" timestamp(3) without time zone,
    "verifiedById" text
);

CREATE TABLE "PaymentMethod" (
    id text NOT NULL,
    type "PaymentMethodType" NOT NULL,
    label text NOT NULL,
    "bankName" text,
    "accountNumber" text,
    "accountName" text NOT NULL,
    "qrImageUrl" text,
    instructions text,
    active boolean DEFAULT true NOT NULL,
    "order" integer DEFAULT 0 NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "PointTransaction" (
    id text NOT NULL,
    "userId" text NOT NULL,
    amount integer NOT NULL,
    reason text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "PostComment" (
    id text NOT NULL,
    "postId" text NOT NULL,
    "authorId" text NOT NULL,
    text text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "PostLike" (
    "postId" text NOT NULL,
    "userId" text NOT NULL
);

CREATE TABLE "PsychologistProfile" (
    id text NOT NULL,
    "userId" text NOT NULL,
    title text NOT NULL,
    place text,
    "experienceYears" integer DEFAULT 0 NOT NULL,
    badge text,
    tags text[],
    categories text[],
    "basePrice" integer NOT NULL,
    "discountPercent" integer DEFAULT 0 NOT NULL,
    "durationMinutes" integer DEFAULT 45 NOT NULL,
    rating double precision DEFAULT 0 NOT NULL,
    "reviewCount" integer DEFAULT 0 NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "PsychologistSlot" (
    id text NOT NULL,
    "psychologistId" text NOT NULL,
    "startAt" timestamp(3) without time zone NOT NULL,
    "isBooked" boolean DEFAULT false NOT NULL
);

CREATE TABLE "ReportScore" (
    id text NOT NULL,
    "reportId" text NOT NULL,
    aspect text NOT NULL,
    value double precision NOT NULL
);

CREATE TABLE "Review" (
    id text NOT NULL,
    "authorId" text NOT NULL,
    "targetUserId" text NOT NULL,
    rating integer NOT NULL,
    comment text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "Session" (
    id text NOT NULL,
    "engagementId" text NOT NULL,
    number integer NOT NULL,
    "startAt" timestamp(3) without time zone NOT NULL,
    "endAt" timestamp(3) without time zone NOT NULL,
    location text,
    status "SessionStatus" DEFAULT 'SCHEDULED'::"SessionStatus" NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "SessionReport" (
    id text NOT NULL,
    "sessionId" text NOT NULL,
    "childId" text NOT NULL,
    "teacherUserId" text NOT NULL,
    "dailyNote" text NOT NULL,
    achievement text,
    "sensoryNote" text,
    "homeTip" text,
    improved text[],
    attention text[],
    "needsAttention" boolean DEFAULT false NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "Subscription" (
    id text NOT NULL,
    "userId" text NOT NULL,
    plan "PlanType" NOT NULL,
    price integer NOT NULL,
    "startsAt" timestamp(3) without time zone NOT NULL,
    "endsAt" timestamp(3) without time zone NOT NULL,
    active boolean DEFAULT false NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "TeacherDocument" (
    id text NOT NULL,
    "teacherId" text NOT NULL,
    type "DocumentType" NOT NULL,
    url text NOT NULL,
    status "VerificationStatus" DEFAULT 'PENDING'::"VerificationStatus" NOT NULL,
    note text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE "TeacherProfile" (
    id text NOT NULL,
    "userId" text NOT NULL,
    title text,
    headline text,
    about text,
    education text,
    "experienceYears" integer DEFAULT 0 NOT NULL,
    "childAgeMin" integer,
    "childAgeMax" integer,
    "pricePerSession" integer DEFAULT 0 NOT NULL,
    availability text,
    area text,
    "radiusKm" integer DEFAULT 10 NOT NULL,
    "verificationStatus" "VerificationStatus" DEFAULT 'UNVERIFIED'::"VerificationStatus" NOT NULL,
    "verifiedAt" timestamp(3) without time zone,
    rating double precision DEFAULT 0 NOT NULL,
    "reviewCount" integer DEFAULT 0 NOT NULL,
    "sessionTarget" integer DEFAULT 16 NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);

CREATE TABLE "TeacherSkill" (
    "teacherId" text NOT NULL,
    skill "Skill" NOT NULL,
    "selfLevel" integer NOT NULL,
    level integer NOT NULL,
    "adminAdjusted" boolean DEFAULT false NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);

CREATE TABLE "TeacherSpecialization" (
    "teacherId" text NOT NULL,
    "needOptionId" text NOT NULL
);

CREATE TABLE "User" (
    id text NOT NULL,
    role "Role" NOT NULL,
    "fullName" text NOT NULL,
    nickname text,
    email text,
    phone text,
    "passwordHash" text NOT NULL,
    "avatarUrl" text,
    domicile text,
    latitude double precision,
    longitude double precision,
    "ktpUrl" text,
    points integer DEFAULT 0 NOT NULL,
    "isActive" boolean DEFAULT true NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "isDemo" boolean DEFAULT false NOT NULL
);

ALTER TABLE ONLY "Application"
    ADD CONSTRAINT "Application_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "ChildNeed"
    ADD CONSTRAINT "ChildNeed_pkey" PRIMARY KEY ("childId", "needOptionId");

ALTER TABLE ONLY "Child"
    ADD CONSTRAINT "Child_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "CommunityPost"
    ADD CONSTRAINT "CommunityPost_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Consultation"
    ADD CONSTRAINT "Consultation_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Engagement"
    ADD CONSTRAINT "Engagement_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "MatchSkip"
    ADD CONSTRAINT "MatchSkip_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "MoodCheckin"
    ADD CONSTRAINT "MoodCheckin_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "NeedOption"
    ADD CONSTRAINT "NeedOption_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Notification"
    ADD CONSTRAINT "Notification_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "PaymentMethod"
    ADD CONSTRAINT "PaymentMethod_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Payment"
    ADD CONSTRAINT "Payment_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "PointTransaction"
    ADD CONSTRAINT "PointTransaction_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "PostComment"
    ADD CONSTRAINT "PostComment_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "PostLike"
    ADD CONSTRAINT "PostLike_pkey" PRIMARY KEY ("postId", "userId");

ALTER TABLE ONLY "PsychologistProfile"
    ADD CONSTRAINT "PsychologistProfile_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "PsychologistSlot"
    ADD CONSTRAINT "PsychologistSlot_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "ReportScore"
    ADD CONSTRAINT "ReportScore_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Review"
    ADD CONSTRAINT "Review_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "SessionReport"
    ADD CONSTRAINT "SessionReport_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Session"
    ADD CONSTRAINT "Session_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "Subscription"
    ADD CONSTRAINT "Subscription_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "TeacherDocument"
    ADD CONSTRAINT "TeacherDocument_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "TeacherProfile"
    ADD CONSTRAINT "TeacherProfile_pkey" PRIMARY KEY (id);

ALTER TABLE ONLY "TeacherSkill"
    ADD CONSTRAINT "TeacherSkill_pkey" PRIMARY KEY ("teacherId", skill);

ALTER TABLE ONLY "TeacherSpecialization"
    ADD CONSTRAINT "TeacherSpecialization_pkey" PRIMARY KEY ("teacherId", "needOptionId");

ALTER TABLE ONLY "User"
    ADD CONSTRAINT "User_pkey" PRIMARY KEY (id);

CREATE UNIQUE INDEX "Application_childId_teacherUserId_key" ON "Application" USING btree ("childId", "teacherUserId");

CREATE INDEX "Application_teacherUserId_idx" ON "Application" USING btree ("teacherUserId");

CREATE INDEX "Child_parentId_idx" ON "Child" USING btree ("parentId");

CREATE INDEX "CommunityPost_topic_createdAt_idx" ON "CommunityPost" USING btree (topic, "createdAt");

CREATE INDEX "Consultation_parentId_idx" ON "Consultation" USING btree ("parentId");

CREATE INDEX "Consultation_psychologistId_idx" ON "Consultation" USING btree ("psychologistId");

CREATE UNIQUE INDEX "Consultation_slotId_key" ON "Consultation" USING btree ("slotId");

CREATE UNIQUE INDEX "Engagement_applicationId_key" ON "Engagement" USING btree ("applicationId");

CREATE INDEX "Engagement_parentId_idx" ON "Engagement" USING btree ("parentId");

CREATE INDEX "Engagement_teacherUserId_idx" ON "Engagement" USING btree ("teacherUserId");

CREATE UNIQUE INDEX "MatchSkip_actorId_childId_teacherUserId_key" ON "MatchSkip" USING btree ("actorId", "childId", "teacherUserId");

CREATE INDEX "MatchSkip_actorId_createdAt_idx" ON "MatchSkip" USING btree ("actorId", "createdAt");

CREATE UNIQUE INDEX "MoodCheckin_childId_userId_date_key" ON "MoodCheckin" USING btree ("childId", "userId", date);

CREATE UNIQUE INDEX "NeedOption_label_key" ON "NeedOption" USING btree (label);

CREATE INDEX "Notification_userId_createdAt_idx" ON "Notification" USING btree ("userId", "createdAt");

CREATE UNIQUE INDEX "Payment_invoiceNo_key" ON "Payment" USING btree ("invoiceNo");

CREATE INDEX "Payment_payeeUserId_status_idx" ON "Payment" USING btree ("payeeUserId", status);

CREATE INDEX "Payment_status_createdAt_idx" ON "Payment" USING btree (status, "createdAt");

CREATE UNIQUE INDEX "PsychologistProfile_userId_key" ON "PsychologistProfile" USING btree ("userId");

CREATE UNIQUE INDEX "PsychologistSlot_psychologistId_startAt_key" ON "PsychologistSlot" USING btree ("psychologistId", "startAt");

CREATE UNIQUE INDEX "ReportScore_reportId_aspect_key" ON "ReportScore" USING btree ("reportId", aspect);

CREATE UNIQUE INDEX "Review_authorId_targetUserId_key" ON "Review" USING btree ("authorId", "targetUserId");

CREATE UNIQUE INDEX "SessionReport_sessionId_key" ON "SessionReport" USING btree ("sessionId");

CREATE UNIQUE INDEX "Session_engagementId_number_key" ON "Session" USING btree ("engagementId", number);

CREATE INDEX "Session_startAt_idx" ON "Session" USING btree ("startAt");

CREATE UNIQUE INDEX "TeacherProfile_userId_key" ON "TeacherProfile" USING btree ("userId");

CREATE UNIQUE INDEX "User_email_key" ON "User" USING btree (email);

CREATE INDEX "User_isDemo_role_idx" ON "User" USING btree ("isDemo", role);

CREATE UNIQUE INDEX "User_phone_key" ON "User" USING btree (phone);

CREATE INDEX "User_role_idx" ON "User" USING btree (role);

ALTER TABLE ONLY "Application"
    ADD CONSTRAINT "Application_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Application"
    ADD CONSTRAINT "Application_teacherUserId_fkey" FOREIGN KEY ("teacherUserId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "ChildNeed"
    ADD CONSTRAINT "ChildNeed_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "ChildNeed"
    ADD CONSTRAINT "ChildNeed_needOptionId_fkey" FOREIGN KEY ("needOptionId") REFERENCES "NeedOption"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Child"
    ADD CONSTRAINT "Child_parentId_fkey" FOREIGN KEY ("parentId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "CommunityPost"
    ADD CONSTRAINT "CommunityPost_authorId_fkey" FOREIGN KEY ("authorId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Consultation"
    ADD CONSTRAINT "Consultation_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY "Consultation"
    ADD CONSTRAINT "Consultation_parentId_fkey" FOREIGN KEY ("parentId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Consultation"
    ADD CONSTRAINT "Consultation_psychologistId_fkey" FOREIGN KEY ("psychologistId") REFERENCES "PsychologistProfile"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Consultation"
    ADD CONSTRAINT "Consultation_slotId_fkey" FOREIGN KEY ("slotId") REFERENCES "PsychologistSlot"(id) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY "Engagement"
    ADD CONSTRAINT "Engagement_applicationId_fkey" FOREIGN KEY ("applicationId") REFERENCES "Application"(id) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY "Engagement"
    ADD CONSTRAINT "Engagement_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Engagement"
    ADD CONSTRAINT "Engagement_parentId_fkey" FOREIGN KEY ("parentId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Engagement"
    ADD CONSTRAINT "Engagement_teacherUserId_fkey" FOREIGN KEY ("teacherUserId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "MatchSkip"
    ADD CONSTRAINT "MatchSkip_actorId_fkey" FOREIGN KEY ("actorId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "MatchSkip"
    ADD CONSTRAINT "MatchSkip_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "MatchSkip"
    ADD CONSTRAINT "MatchSkip_teacherUserId_fkey" FOREIGN KEY ("teacherUserId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "MoodCheckin"
    ADD CONSTRAINT "MoodCheckin_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "MoodCheckin"
    ADD CONSTRAINT "MoodCheckin_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Notification"
    ADD CONSTRAINT "Notification_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Payment"
    ADD CONSTRAINT "Payment_manualMethodId_fkey" FOREIGN KEY ("manualMethodId") REFERENCES "PaymentMethod"(id) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY "Payment"
    ADD CONSTRAINT "Payment_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PointTransaction"
    ADD CONSTRAINT "PointTransaction_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PostComment"
    ADD CONSTRAINT "PostComment_authorId_fkey" FOREIGN KEY ("authorId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PostComment"
    ADD CONSTRAINT "PostComment_postId_fkey" FOREIGN KEY ("postId") REFERENCES "CommunityPost"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PostLike"
    ADD CONSTRAINT "PostLike_postId_fkey" FOREIGN KEY ("postId") REFERENCES "CommunityPost"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PostLike"
    ADD CONSTRAINT "PostLike_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PsychologistProfile"
    ADD CONSTRAINT "PsychologistProfile_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "PsychologistSlot"
    ADD CONSTRAINT "PsychologistSlot_psychologistId_fkey" FOREIGN KEY ("psychologistId") REFERENCES "PsychologistProfile"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "ReportScore"
    ADD CONSTRAINT "ReportScore_reportId_fkey" FOREIGN KEY ("reportId") REFERENCES "SessionReport"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Review"
    ADD CONSTRAINT "Review_authorId_fkey" FOREIGN KEY ("authorId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Review"
    ADD CONSTRAINT "Review_targetUserId_fkey" FOREIGN KEY ("targetUserId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "SessionReport"
    ADD CONSTRAINT "SessionReport_childId_fkey" FOREIGN KEY ("childId") REFERENCES "Child"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "SessionReport"
    ADD CONSTRAINT "SessionReport_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "Session"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "SessionReport"
    ADD CONSTRAINT "SessionReport_teacherUserId_fkey" FOREIGN KEY ("teacherUserId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Session"
    ADD CONSTRAINT "Session_engagementId_fkey" FOREIGN KEY ("engagementId") REFERENCES "Engagement"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "Subscription"
    ADD CONSTRAINT "Subscription_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "TeacherDocument"
    ADD CONSTRAINT "TeacherDocument_teacherId_fkey" FOREIGN KEY ("teacherId") REFERENCES "TeacherProfile"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "TeacherProfile"
    ADD CONSTRAINT "TeacherProfile_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "TeacherSkill"
    ADD CONSTRAINT "TeacherSkill_teacherId_fkey" FOREIGN KEY ("teacherId") REFERENCES "TeacherProfile"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "TeacherSpecialization"
    ADD CONSTRAINT "TeacherSpecialization_needOptionId_fkey" FOREIGN KEY ("needOptionId") REFERENCES "NeedOption"(id) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "TeacherSpecialization"
    ADD CONSTRAINT "TeacherSpecialization_teacherId_fkey" FOREIGN KEY ("teacherId") REFERENCES "TeacherProfile"(id) ON UPDATE CASCADE ON DELETE CASCADE;
