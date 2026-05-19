package com.watchauth.service;

import com.watchauth.model.PartnerUser;
import com.watchauth.repository.PartnerUserRepository;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.bcrypt.BCrypt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

/**
 * Partner users persisted in MySQL ({@code partner_users}). Usernames are stored lowercase.
 */
@Service
public class PartnerUserService {

    private final PartnerUserRepository partnerUserRepository;

    public PartnerUserService(PartnerUserRepository partnerUserRepository) {
        this.partnerUserRepository = partnerUserRepository;
    }

    @Transactional
    public PartnerUser register(String username, String rawPassword, String org, String role) {
        String key = username.toLowerCase();
        if (partnerUserRepository.existsByUsername(key)) {
            throw new IllegalArgumentException("User already exists");
        }
        String hash = BCrypt.hashpw(rawPassword, BCrypt.gensalt());
        PartnerUser u = new PartnerUser(key, hash, org, role);
        try {
            return partnerUserRepository.save(u);
        } catch (DataIntegrityViolationException e) {
            throw new IllegalArgumentException("User already exists");
        }
    }

    @Transactional(readOnly = true)
    public Optional<PartnerUser> findByUsername(String username) {
        return partnerUserRepository.findByUsername(username.toLowerCase());
    }

    public boolean verifyPassword(PartnerUser user, String rawPassword) {
        return BCrypt.checkpw(rawPassword, user.getPasswordHash());
    }
}
