ModsType =
{
	LOCAL = 1,
	PROS = 2,
}

ModSubscribeState =
{
    NONE = 0,
    INSTALLED = 1,
    DOWNLOADING = 2,
    INSUFFICIENT_SPACE = 3,
}

NetSessionEventType = 
{
    NONE = 0,
    MEMBER_ADDED = "memberadded",
    MEMBER_REMOVED = "memberremoved",
    JOIN_BLOCKED = "netsessionjoinblocked",
    NET_SESSION_ENDED = "netsessionended",
    CONNECTION_TIMEOUT = "connectiontimeout",
}

NetSessionPlayerRemoveReason =
{
    LEFT = 0,
    KICKED = 1,
    BAD_CONNECTION = 2,
    VERSION_MISMATCH = 3,
    MOD_MISMATCH = 4,
    HOST_CLOSE = 5,
}

NetSessionMatchmakingError = 
{
    NONE = 0,
    UNKNOWN = 1,
    NO_SUCH_SESSION = 2,
    SESSION_FULL = 3,
    JIP_DISABLED = 4,
}

NetSessionVisibility =
{
    CLOSED = 0,
    OPEN = 1,
}

MultiplayerMenuState =
{
    MAIN_SCREEN = "mainScreen",
    PARTY_SCREEN = "partyScreen",
}

NetSessionOpStatusType =
{
    OK = 0,
    PENDING = 1,
    ERROR = 2,
}

NetSessionOpType =
{
    NONE = 0,
    CREATE = 1,
    REGENERATE_INVITE_CODE = 2,
    JOIN_BY_ID = 3,
    JOIN_BY_INVITE_CODE = 4,
    JOIN_BY_MEMBER_ID = 5,
    KICK_MEMBER = 6,
    LEAVE = 7,
    REFRESH_LIST = 8,
}

NetSessionOpState =
{
    IDLE = 0,
    PENDING = 1,
}

NetSessionModState =
{
    NOT_PRESENT = 0,
    DOWNLOADING = 1,
    INSTALLED = 2,
}

NetSessionModVisibility =
{
	PUBLIC = 0,
	FRIENDSONLY = 1,
	PRIVATE = 2,
	UNLISTED = 3,
}

