using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class PlayAudio : MonoBehaviour
{
    public AudioSource aus;

    public AudioClip[] indo_au;

    /*
    private void Awake()
    {
        aus = GetComponent<AudioSource>();
    }*/

    public void playIndoAU(int num)
    {
        aus.clip = indo_au[num - 1];
        aus.PlayOneShot(aus.clip);
    }
    
}
