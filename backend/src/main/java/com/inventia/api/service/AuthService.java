package com.inventia.api.service;

import com.inventia.api.dto.LoginRequest;
import com.inventia.api.dto.RegisterRequest;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

@Service
public class AuthService {

    private final JdbcTemplate jdbcTemplate;
    private final BCryptPasswordEncoder passwordEncoder;

    public AuthService(JdbcTemplate jdbcTemplate, BCryptPasswordEncoder passwordEncoder) {
        this.jdbcTemplate = jdbcTemplate;
        this.passwordEncoder = passwordEncoder;
    }

    public Map<String, Object> register(RegisterRequest request) {
        String emailNormalizado = request.getEmail().trim().toLowerCase();

        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM usuarios WHERE LOWER(email) = ?",
                Integer.class,
                emailNormalizado
        );

        if (count != null && count > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "El correo electrónico ya está registrado");
        }

        String hash = passwordEncoder.encode(request.getPassword());

        return jdbcTemplate.queryForMap(
                """
                INSERT INTO usuarios (nombre, nombre_negocio, email, password_hash)
                VALUES (?, ?, ?, ?)
                RETURNING id, nombre, nombre_negocio, email, fecha_registro
                """,
                request.getNombre().trim(),
                request.getNombreNegocio().trim(),
                emailNormalizado,
                hash
        );
    }

    public Map<String, Object> login(LoginRequest request) {
        String emailNormalizado = request.getEmail().trim().toLowerCase();

        Map<String, Object> usuario;
        try {
            usuario = jdbcTemplate.queryForMap(
                    """
                    SELECT id, nombre, nombre_negocio, email, password_hash
                    FROM usuarios
                    WHERE LOWER(email) = ?
                    """,
                    emailNormalizado
            );
        } catch (EmptyResultDataAccessException ex) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Correo o contraseña incorrectos");
        }

        String hashGuardado = (String) usuario.get("password_hash");
        if (!passwordEncoder.matches(request.getPassword(), hashGuardado)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Correo o contraseña incorrectos");
        }

        Long userId = ((Number) usuario.get("id")).longValue();
        jdbcTemplate.update(
                "UPDATE usuarios SET ultimo_acceso = CURRENT_TIMESTAMP WHERE id = ?",
                userId
        );

        return Map.of(
                "id", usuario.get("id"),
                "nombre", usuario.get("nombre"),
                "nombreNegocio", usuario.get("nombre_negocio") != null ? usuario.get("nombre_negocio") : "",
                "email", usuario.get("email"),
                "mensaje", "Inicio de sesión correcto"
        );
    }
}