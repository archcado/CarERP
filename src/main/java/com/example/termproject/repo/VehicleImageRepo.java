package com.example.termproject.repo;


import com.example.termproject.entity.VehicleImage;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface VehicleImageRepo 
        extends JpaRepository<VehicleImage, Long>{


    List<VehicleImage> findByVehicleVehicleIdOrderByDisplayOrderAsc(
            String vehicleId
    );


}