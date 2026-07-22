package com.example.termproject.dto;


import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;


@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class VehicleImageDTO {


    private Long imageId;


    private String imageUrl;


    private Boolean isMain;


    private Integer displayOrder;



}