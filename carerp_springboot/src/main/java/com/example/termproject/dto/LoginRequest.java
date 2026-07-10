package com.example.termproject.dto;

<<<<<<< HEAD

public class LoginRequest {
	private String account;
	private String password;
	public String getPassword() {
		return password;
	}
	public String getAccount() {
		return account;
	}
	public void setAccount(String account) {
		this.account = account;
	}
	public void setPassword(String password) {
		this.password = password;
	}
	
	
}
=======
import lombok.Data;

@Data
public class LoginRequest {

    private String account;
    private String password;

}
>>>>>>> login
