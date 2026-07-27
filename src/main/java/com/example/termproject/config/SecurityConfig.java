package com.example.termproject.config;

import java.util.List;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import lombok.RequiredArgsConstructor;

@Configuration
@EnableMethodSecurity
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthenticationFilter jwtAuthenticationFilter;

    @Bean
    public SecurityFilterChain securityFilterChain(
            HttpSecurity http
    ) throws Exception {

        http
            /*
             * JWT 不使用 Session Cookie，
             * 因此關閉 CSRF。
             */
            .csrf(csrf -> csrf.disable())

            /*
             * 使用下方統一的 CORS 設定。
             */
            .cors(cors ->
                cors.configurationSource(corsConfigurationSource())
            )

            /*
             * JWT 採無狀態登入。
             * Spring Security 不建立 HttpSession。
             */
            .sessionManagement(session ->
                session.sessionCreationPolicy(
                    SessionCreationPolicy.STATELESS
                )
            )

            .authorizeHttpRequests(auth -> auth

                /*
                 * 放行瀏覽器 CORS 預檢請求。
                 * 必須放在其他權限規則之前。
                 */
                .requestMatchers(HttpMethod.OPTIONS, "/**")
                    .permitAll()

                /*
                 * 登入 API。
                 *
                 * 暫時同時放行兩種路徑，
                 * 等確認 AuthController 實際路徑後可刪除其中一個。
                 */
                .requestMatchers(
                    HttpMethod.POST,
                    "/api/auth/login",
                    "/api/auth/quick-login",
                    "/api/auth/forgot-password",
                    "/api/auth/forgot-password/send-code",
                    "/api/auth/forgot-password/verify-code"
                )
                    .permitAll()

                /*
                 * Spring Boot 公開資源與錯誤轉發。
                 */
                .requestMatchers(
                    "/",
                    "/index.html",
                    "/favicon.ico",
                    "/error",
                    "/pages/**",
                    "/assets/**",
                    "/scripts/**",
                    "/css/**",
                    "/images/**"
                )
                    .permitAll()

                /*
                 * 系統管理員 API。
                 */
                .requestMatchers("/api/admin/**")
                    .hasRole("ADMIN")

                .requestMatchers("/api/employees/**", "/api/users/**")
                    .hasRole("ADMIN")

                /*
                 * 帳務 API。
                 * 系統管理員與帳務人員可以使用。
                 */
                .requestMatchers("/api/accounting/**")
                    .hasAnyRole("ADMIN", "ACCOUNTING")

                /*
                 * 業務 API。
                 * 系統管理員與業務人員可以使用。
                 */
                .requestMatchers("/api/sales/customer-assignments/**")
                    .hasRole("ADMIN")

                .requestMatchers(HttpMethod.GET, "/api/sales/**")
                    .hasAnyRole("ADMIN", "SALES")

                .requestMatchers("/api/sales/**")
                    .hasAnyRole("ADMIN", "SALES")

                .requestMatchers(HttpMethod.GET, "/api/vehicles/**")
                    .hasAnyRole("ADMIN", "SALES", "ACCOUNTING")

                .requestMatchers(HttpMethod.GET, "/api/customers/search")
                    .permitAll()

                /*
                 * 簽名圖片：以 UUID 檔名保護，公開讀取供合約預覽頁顯示。
                 */
                .requestMatchers(HttpMethod.GET, "/api/documents/*/customer-sign/image", "/api/documents/*/sale-sign/image", "/api/documents/*/file")
                    .permitAll()
                .requestMatchers("/api/vehicles/**")
                    .hasAnyRole("ADMIN", "ACCOUNTING")

                .requestMatchers("/api/customers/**")
                    .hasAnyRole("ADMIN", "SALES")

                /*
                 * 其他未特別設定的 API，
                 * 只要持有有效 JWT 即可進入。
                 */
                .anyRequest()
                    .authenticated()
            )

            /*
             * JWT Filter 必須放在帳密登入 Filter 前面。
             */
            .addFilterBefore(
                jwtAuthenticationFilter,
                UsernamePasswordAuthenticationFilter.class
            );

        return http.build();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {

        CorsConfiguration configuration =
                new CorsConfiguration();

        /*
         * 前端 Live Server 來源。
         * localhost 與 127.0.0.1 在瀏覽器中是不同來源。
         */
        configuration.setAllowedOrigins(List.of(
                "http://127.0.0.1:5500",
                "http://localhost:5500"
        ));

        configuration.setAllowedMethods(List.of(
                "GET",
                "POST",
                "PUT",
                "PATCH",
                "DELETE",
                "OPTIONS"
        ));

        configuration.setAllowedHeaders(List.of(
                "Authorization",
                "Content-Type",
                "Accept"
        ));

        configuration.setExposedHeaders(List.of(
                "Authorization"
        ));

        /*
         * JWT 放在 Authorization Header，
         * 不依賴 Session Cookie，因此設為 false。
         */
        configuration.setAllowCredentials(false);

        /*
         * 預檢結果快取一小時。
         */
        configuration.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source =
                new UrlBasedCorsConfigurationSource();

        source.registerCorsConfiguration(
                "/**",
                configuration
        );

        return source;
    }
}
