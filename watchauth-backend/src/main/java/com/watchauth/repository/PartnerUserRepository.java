package com.watchauth.repository;

import com.watchauth.model.PartnerUser;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface PartnerUserRepository extends JpaRepository<PartnerUser, Long> {

    Optional<PartnerUser> findByUsername(String username);

    boolean existsByUsername(String username);
}
