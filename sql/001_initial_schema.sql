CREATE TABLE dbo.CampaignMaster (
    CampaignId BIGINT IDENTITY(1,1) PRIMARY KEY,
    CampaignCode NVARCHAR(100) NOT NULL UNIQUE,
    CampaignName NVARCHAR(200) NOT NULL,
    LandingPageUrl NVARCHAR(500) NOT NULL,
    IsActive BIT NOT NULL DEFAULT 1,
    StartDate DATETIME2 NOT NULL,
    EndDate DATETIME2 NULL,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

CREATE TABLE dbo.TaxpayerRecipient (
    RecipientId BIGINT IDENTITY(1,1) PRIMARY KEY,
    CampaignId BIGINT NOT NULL,
    EncryptedTokenHash VARBINARY(64) NOT NULL,
    NtnMasked NVARCHAR(20) NULL,
    SmsSentAt DATETIME2 NULL,
    FirstClickAt DATETIME2 NULL,
    LastClickAt DATETIME2 NULL,
    ClickCount INT NOT NULL DEFAULT 0,
    IsActive BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_TaxpayerRecipient_Campaign FOREIGN KEY (CampaignId) REFERENCES dbo.CampaignMaster(CampaignId)
);

CREATE TABLE dbo.UserSession (
    SessionId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    CampaignId BIGINT NOT NULL,
    RecipientId BIGINT NOT NULL,
    SessionStart DATETIME2 NOT NULL,
    SessionEnd DATETIME2 NULL,
    DurationSeconds INT NULL,
    IsReturnVisit BIT NOT NULL DEFAULT 0,
    VisitNumber INT NOT NULL DEFAULT 1,
    IpAddress NVARCHAR(64) NULL,
    Country NVARCHAR(100) NULL,
    City NVARCHAR(100) NULL,
    BrowserName NVARCHAR(100) NULL,
    OperatingSystem NVARCHAR(100) NULL,
    DeviceType NVARCHAR(50) NULL,
    UserAgent NVARCHAR(1024) NULL,
    ScreenResolution NVARCHAR(50) NULL,
    IsMobile BIT NOT NULL DEFAULT 0,
    IsBot BIT NOT NULL DEFAULT 0,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_UserSession_Campaign FOREIGN KEY (CampaignId) REFERENCES dbo.CampaignMaster(CampaignId),
    CONSTRAINT FK_UserSession_Recipient FOREIGN KEY (RecipientId) REFERENCES dbo.TaxpayerRecipient(RecipientId)
);

CREATE TABLE dbo.EventLog (
    EventId BIGINT IDENTITY(1,1) NOT NULL,
    EventDateKey AS (CONVERT(INT, FORMAT(EventTime, 'yyyyMMdd'))) PERSISTED,
    SessionId UNIQUEIDENTIFIER NOT NULL,
    EventType NVARCHAR(100) NOT NULL,
    EventTime DATETIME2 NOT NULL,
    EventValue NVARCHAR(4000) NULL,
    DurationSeconds INT NULL,
    ScrollDepth DECIMAL(5,2) NULL,
    PageUrl NVARCHAR(1000) NULL,
    ExtraJson NVARCHAR(MAX) NULL,
    DedupeKey NVARCHAR(150) NULL,
    CONSTRAINT PK_EventLog PRIMARY KEY CLUSTERED (EventDateKey, EventId),
    CONSTRAINT FK_EventLog_Session FOREIGN KEY (SessionId) REFERENCES dbo.UserSession(SessionId)
);

CREATE INDEX IX_EventLog_Session_EventTime ON dbo.EventLog(SessionId, EventTime DESC);
CREATE INDEX IX_EventLog_EventType_EventTime ON dbo.EventLog(EventType, EventTime DESC);
CREATE INDEX IX_UserSession_Campaign_Start ON dbo.UserSession(CampaignId, SessionStart DESC);
CREATE INDEX IX_TaxpayerRecipient_Campaign ON dbo.TaxpayerRecipient(CampaignId);
