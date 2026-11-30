package edu.gmu.cs321.events_resources.integration;

import java.time.Duration;
import java.util.Map;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * NotificationsClient: asks the Notifications subsystem (Subsystem 6) to notify a user.
 *
 * Used for notifications WE trigger, like the registration confirmation.
 * Event reminders are not sent from here: Notifications reads our list
 * (GET /registrations/reminders) and schedules them itself.
 *
 * We also send "userId", because their request has no field yet for who the
 * notification is for (we've asked them to add it).
 *
 * send() returns false instead of throwing when Notifications is down, slow
 * (2 s timeout) or says no, so a notification problem never breaks our own features.
 *
 * FALLBACK FOR THE INTEGRATION SPRINT
 * Notifications' main branch doesn't have /api/notifications/template yet (it answers 404).
 * What it does have is their inbox: POST /api/inbox/notifications with
 * {"title", "message", "notificationType"}. So when the template endpoint answers 404,
 * we write the message text ourselves and put it in their inbox instead.
 * Their inbox is one shared in-memory list with no userId, so every message shows up
 * there for everyone. Once they ship the template endpoint, the first call succeeds
 * and the fallback never runs.
 */


@Component
public class NotificationsClient {
    public static final String EVENT_REMINDER = "event_reminder";
    public static final String REGISTRATION = "registration";

    private static final Logger log = LoggerFactory.getLogger(NotificationsClient.class);
    private static final Duration TIMEOUT = Duration.ofSeconds(2);

    /** The JSON body we send. title = null lets Notifications use the template's own title. */
    public record TemplateRequest(String templateId, UUID userId, Map<String, String> params, String title) {
    }

    /** The fallback body for their inbox. "Events" is one of their NotfiTypes values. */
    public record InboxRequest(String title, String message, String notificationType) {
    }

    static final String TEMPLATE_PATH = "/api/notifications/template";
    static final String INBOX_PATH = "/api/inbox/notifications";

    private final RestClient notifications;

    @Autowired
    public NotificationsClient(@Value("${notifications.url}") String notificationsUrl) {
        this(RestClient.builder()
                .baseUrl(notificationsUrl)
                .requestFactory(withTimeouts()));
    }

    /** For the unit test, which plugs in a fake Notifications server. */
    NotificationsClient(RestClient.Builder builder) {
        this.notifications = builder.build();
    }

    private static SimpleClientHttpRequestFactory withTimeouts() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(TIMEOUT);
        factory.setReadTimeout(TIMEOUT);
        return factory;
    }

    /**
     * Sends one templated notification to one user.
     * Returns true if Notifications accepted it (any 2xx answer), false otherwise.
     * RestClientException covers both "answered with an error" and "no answer at all".
     * A 404 means their template endpoint doesn't exist yet, so we try their inbox instead.
     */
    public boolean send(String templateId, UUID userId, Map<String, String> params) {
        try {
            notifications.post()
                    .uri(TEMPLATE_PATH)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(new TemplateRequest(templateId, userId, params, null))
                    .retrieve()
                    .toBodilessEntity();
            return true;
        } catch (HttpClientErrorException.NotFound e) {
            return sendToInbox(templateId, userId, params);
        } catch (RestClientException e) {
            log.warn("Notifications didn't accept '{}' for user {}: {}", templateId, userId, e.getMessage());
            return false;
        }
    }

    /** The fallback: the same message, written out by us, posted to their shared inbox. */
    private boolean sendToInbox(String templateId, UUID userId, Map<String, String> params) {
        try {
            notifications.post()
                    .uri(INBOX_PATH)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(inboxMessage(templateId, params))
                    .retrieve()
                    .toBodilessEntity();
            log.info("Notifications has no template endpoint; sent '{}' for user {} to their inbox", templateId, userId);
            return true;
        } catch (RestClientException e) {
            log.warn("Notifications' inbox didn't accept '{}' for user {}: {}", templateId, userId, e.getMessage());
            return false;
        }
    }

    /**
     * Writes the text their template would have produced.
     * The registration wording matches their "registration" template exactly.
     */
    static InboxRequest inboxMessage(String templateId, Map<String, String> params) {
        String title = params.getOrDefault("title", "");
        String link = params.getOrDefault("link", "");

        String heading;
        String message;
        if (REGISTRATION.equals(templateId)) {
            heading = "Registration confirmed: " + title;
            message = "You have successfully registered for " + title
                    + " on " + params.getOrDefault("date", "")
                    + " at " + params.getOrDefault("time", "") + ". " + link;
        } else if (EVENT_REMINDER.equals(templateId)) {
            heading = "Event reminder: " + title;
            message = "Reminder: " + title + " is in " + params.getOrDefault("days", "")
                    + " day(s) at " + params.getOrDefault("location", "") + ". " + link;
        } else {
            heading = templateId;
            message = String.join(" ", params.values());
        }
        return new InboxRequest(heading.trim(), message.trim(), "Events");
    }

}
