package edu.gmu.cs321.events_resources.common;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * WebConfig: tells Spring "run AuthInterceptor before requests to these URLs".
 *
 * Without this class, AuthInterceptor would exist but never run.
 * The interceptor itself decides which of these URLs are public and which need a login.
 */
@Configuration // "this class holds settings for Spring", read once at startup
public class WebConfig implements WebMvcConfigurer {

    private final AuthInterceptor authInterceptor;
    private final String[] allowedOrigins;

    public WebConfig(AuthInterceptor authInterceptor, // Spring passes in the @Component AuthInterceptor
                     @Value("${cors.allowed-origins}") String[] allowedOrigins) {
        this.authInterceptor = authInterceptor;
        this.allowedOrigins = allowedOrigins;
    }

    /**
     * CORS: lets web pages from OTHER origins call our API from the browser.
     *
     * The Application Tracker's calendar (Subsystem 2) runs on its own port
     * (http://localhost:8083 in the integration compose) and reads
     * GET /users/{userId}/events/registered. Without this, the browser blocks
     * that call because the page and our API are on different origins.
     *
     * Only read requests are allowed, and only from the origins listed in
     * cors.allowed-origins (CORS_ALLOWED_ORIGINS, comma-separated). The login
     * token is still checked by AuthInterceptor as usual.
     */
    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/users/**")
                .allowedOrigins(allowedOrigins)
                .allowedMethods("GET", "OPTIONS")
                .allowedHeaders("Authorization", "Content-Type");
        registry.addMapping("/events/**")
                .allowedOrigins(allowedOrigins)
                .allowedMethods("GET", "OPTIONS")
                .allowedHeaders("Authorization", "Content-Type");
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(authInterceptor)
                // ** = "anything after this", e.g. /events/5/register
                .addPathPatterns("/events", "/events/**", "/users/**", "/opportunities", "/opportunities/**", "/resources", "/resources/**", "/session/me", "/registrations/**");
        // URLs not listed here (like /hello and POST /session/login) skip the auth check entirely.
    }
}
